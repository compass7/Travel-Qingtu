"""Async itinerary generation pipeline: outline -> parallel days -> verify -> transit -> budget."""

from __future__ import annotations

import asyncio
import re
from datetime import UTC, datetime, time
from typing import Any
from uuid import UUID

import structlog
from pydantic import BaseModel, ConfigDict, Field, ValidationError
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker
from sqlalchemy.orm import selectinload

from app.core.config import Settings
from app.core.errors import ErrorCode
from app.db.models import AiCall, GenerationJob, GenerationJobEvent, Trip, TripDay, TripNode
from app.domain.models import (
    DayDraft,
    DayOutline,
    JobStage,
    JobStatus,
    PoiResult,
    TransitEstimate,
    TripStatus,
)
from app.providers.llm.base import LlmProvider, LlmResponse
from app.providers.maps.base import MapsProvider
from app.providers.media.base import MediaStoreProvider
from app.schemas.jobs import TripGenerateRequest
from app.schemas.media import DestinationMediaResponse
from app.services.generation.prompts import (
    GEN_DAY_PROMPT_VERSION,
    GEN_DAY_SYSTEM_PROMPT,
    OUTLINE_PROMPT_VERSION,
    OUTLINE_SYSTEM_PROMPT,
    build_day_user_prompt,
    build_outline_user_prompt,
)
from app.services.generation.verifier import PoiVerifier
from app.services.media_service import MediaService

logger = structlog.get_logger(__name__)

_MAX_DAY_CONCURRENCY = 5
_MAX_SCHEMA_RETRIES = 2


class OutlinePayload(BaseModel):
    """Structured LLM output for stage 1 outline generation."""

    model_config = ConfigDict(extra="forbid")

    tagline: str = Field(min_length=1)
    days: list[DayOutline] = Field(min_length=1, max_length=10)


def _parse_hhmm(value: str) -> time:
    """Parse 'HH:MM' string into datetime.time with safe fallback."""
    parts = value.strip().split(":")
    try:
        hour = max(0, min(23, int(parts[0])))
        minute = max(0, min(59, int(parts[1]))) if len(parts) > 1 else 0
        return time(hour=hour, minute=minute)
    except (ValueError, IndexError):
        return time(hour=10, minute=0)


def _extract_amap_city(destination: str) -> str:
    """Extract city name from formatted destination like '四川 · 成都' -> '成都'."""
    for sep in ("·", "/", "-", " "):
        if sep in destination:
            tail = destination.rsplit(sep, 1)[-1].strip()
            if tail:
                return tail
    return destination.strip()


def _strip_parenthetical_note(title: str) -> str:
    """Remove trailing/embedded parenthetical notes for secondary POI matching."""
    cleaned = re.sub(r"[（(][^）)]*[）)]", "", title).strip()
    return cleaned


def _format_request_summary(req: TripGenerateRequest) -> str:
    lines = [
        f"目的地：{req.destination}",
        f"天数：{req.days_count}",
        f"同行人：{req.companions}",
        f"节奏：{req.rhythm}",
        f"预算：{req.budget} 元",
        f"兴趣：{', '.join(req.styles) or '无'}",
        f"约束：{', '.join(req.constraints) or '无'}",
    ]
    if req.start_date:
        lines.append(f"出发日期：{req.start_date.isoformat()}")
    if req.raw_input:
        lines.append(f"原话备注：{req.raw_input}")
    return "\n".join(lines)


class GenerationPipeline:
    """Orchestrates multi-stage async itinerary generation with isolated DB sessions."""

    def __init__(
        self,
        *,
        session_factory: async_sessionmaker[AsyncSession],
        llm_provider: LlmProvider,
        settings: Settings,
        maps_provider: MapsProvider | None = None,
        media_store: MediaStoreProvider | None = None,
    ) -> None:
        self._session_factory = session_factory
        self._llm = llm_provider
        self._settings = settings
        self._maps = maps_provider
        self._media_store = media_store
        self._verifier: PoiVerifier | None = (
            PoiVerifier(
                maps_provider=maps_provider,
                max_concurrency=settings.amap_max_concurrency,
            )
            if maps_provider is not None
            else None
        )

    async def generate_outline(
        self,
        request_summary: str,
    ) -> tuple[OutlinePayload, LlmResponse, int]:
        """Call LLM for stage-1 outline with up to 2 schema error-feedback retries."""
        last_error: str | None = None
        for attempt in range(_MAX_SCHEMA_RETRIES + 1):
            user_prompt = build_outline_user_prompt(request_summary, validation_error=last_error)
            resp = await self._llm.complete_json(
                system_prompt=OUTLINE_SYSTEM_PROMPT,
                user_prompt=user_prompt,
                model=self._settings.llm_main_model,
                timeout_seconds=25.0,
            )
            try:
                outline = OutlinePayload.model_validate_json(resp.content)
            except (ValidationError, ValueError) as exc:
                last_error = str(exc)[:300]
                if attempt == _MAX_SCHEMA_RETRIES:
                    raise
                continue
            return outline, resp, attempt
        raise ValueError("Outline generation exhausted retries")

    async def generate_single_day(
        self,
        *,
        request_summary: str,
        day_outline: DayOutline,
        semaphore: asyncio.Semaphore,
    ) -> tuple[DayDraft, LlmResponse, int]:
        """Generate a single day under the shared concurrency semaphore."""
        async with semaphore:
            last_error: str | None = None
            for attempt in range(_MAX_SCHEMA_RETRIES + 1):
                user_prompt = build_day_user_prompt(
                    request_summary,
                    day_num=day_outline.day_num,
                    theme=day_outline.theme,
                    area=day_outline.area,
                    pace=day_outline.pace,
                    validation_error=last_error,
                )
                resp = await self._llm.complete_json(
                    system_prompt=GEN_DAY_SYSTEM_PROMPT,
                    user_prompt=user_prompt,
                    model=self._settings.llm_main_model,
                    timeout_seconds=40.0,
                )
                try:
                    draft = DayDraft.model_validate_json(resp.content)
                except (ValidationError, ValueError) as exc:
                    last_error = str(exc)[:300]
                    if attempt == _MAX_SCHEMA_RETRIES:
                        raise
                    continue
                return draft, resp, attempt
        raise ValueError(f"Day {day_outline.day_num} generation exhausted retries")

    async def run_job(
        self,
        *,
        job_id: UUID,
        trip_id: UUID,
        user_id: UUID,
        req: TripGenerateRequest,
    ) -> None:
        """Execute full generation pipeline and persist incremental SSE events."""
        request_summary = _format_request_summary(req)
        try:
            await self._emit_stage(job_id, JobStage.OUTLINE, "正在规划整体动线与每日主题")
            outline, outline_resp, outline_retries = await self.generate_outline(request_summary)

            async with self._session_factory() as session:
                if await self._is_canceled(session, job_id):
                    return
                trip = await session.get(Trip, trip_id)
                if trip is not None:
                    trip.tagline = outline.tagline
                session.add(
                    AiCall(
                        user_id=user_id,
                        trip_id=trip_id,
                        job_id=job_id,
                        kind="outline",
                        provider=outline_resp.provider,
                        model=outline_resp.model,
                        prompt_version=OUTLINE_PROMPT_VERSION,
                        input_tokens=outline_resp.input_tokens,
                        output_tokens=outline_resp.output_tokens,
                        latency_ms=outline_resp.latency_ms,
                        retries=outline_retries,
                        ok=True,
                    )
                )
                await session.commit()

            await self._emit_stage(job_id, JobStage.DAYS, "正在并行定制每天精选点位与备选")

            landmark_hint = outline.days[0].area if outline.days else None
            cover_task: asyncio.Task[DestinationMediaResponse | None] | None = (
                asyncio.create_task(
                    self._resolve_cover_isolated(
                        destination=req.destination,
                        landmark_hint=landmark_hint,
                    )
                )
                if self._maps is not None and self._media_store is not None
                else None
            )

            semaphore = asyncio.Semaphore(_MAX_DAY_CONCURRENCY)
            day_tasks = [
                asyncio.create_task(
                    self._run_day_with_context(
                        request_summary=request_summary,
                        day_outline=day_outline,
                        semaphore=semaphore,
                    )
                )
                for day_outline in outline.days[: req.days_count]
            ]

            total_cost = 0
            succeeded_days = 0
            for completed in asyncio.as_completed(day_tasks):
                day_outline, result_or_exc = await completed
                async with self._session_factory() as session:
                    if await self._is_canceled(session, job_id):
                        for t in day_tasks:
                            t.cancel()
                        return

                    if isinstance(result_or_exc, Exception):
                        session.add(
                            TripDay(
                                trip_id=trip_id,
                                day_num=day_outline.day_num,
                                title=day_outline.theme,
                                area=day_outline.area,
                                pace_note=day_outline.pace,
                                status="failed",
                                error_code=str(ErrorCode.LLM_INVALID_OUTPUT),
                            )
                        )
                        await session.commit()
                        continue

                    draft, day_resp, day_retries = result_or_exc
                    day_row = TripDay(
                        trip_id=trip_id,
                        day_num=day_outline.day_num,
                        title=draft.title,
                        area=day_outline.area,
                        pace_note=draft.pace_note or day_outline.pace,
                        status="ready",
                    )
                    session.add(day_row)
                    await session.flush()

                    day_cost = 0
                    for idx, node in enumerate(draft.nodes):
                        day_cost += node.cost
                        session.add(
                            TripNode(
                                day_id=day_row.id,
                                position=idx,
                                start_time=_parse_hhmm(node.time),
                                category=node.category.value,
                                title=node.title,
                                area=node.area or day_outline.area,
                                description=node.desc,
                                duration_min=node.duration_min,
                                cost=node.cost,
                                verified=False,
                                user_modified=False,
                                alternatives=[
                                    alt.model_dump(mode="json") for alt in node.alternatives
                                ],
                            )
                        )

                    total_cost += day_cost
                    succeeded_days += 1
                    session.add(
                        AiCall(
                            user_id=user_id,
                            trip_id=trip_id,
                            job_id=job_id,
                            kind="day",
                            provider=day_resp.provider,
                            model=day_resp.model,
                            prompt_version=GEN_DAY_PROMPT_VERSION,
                            input_tokens=day_resp.input_tokens,
                            output_tokens=day_resp.output_tokens,
                            latency_ms=day_resp.latency_ms,
                            retries=day_retries,
                            ok=True,
                        )
                    )
                    session.add(
                        GenerationJobEvent(
                            job_id=job_id,
                            event_type="day_ready",
                            payload={
                                "day_num": day_outline.day_num,
                                "title": draft.title,
                                "node_count": len(draft.nodes),
                            },
                        )
                    )
                    await session.commit()

            if succeeded_days == 0:
                await self._mark_failed(
                    job_id=job_id,
                    trip_id=trip_id,
                    error_code=ErrorCode.LLM_INVALID_OUTPUT,
                    message="行程生成结果异常，请稍后重试",
                )
                return

            if self._verifier is not None:
                await self._verify_pois_and_transits(
                    verifier=self._verifier,
                    job_id=job_id,
                    trip_id=trip_id,
                    destination=req.destination,
                )

            await self._emit_stage(job_id, JobStage.BUDGET, "正在汇总预算与结余")

            resolved_cover: DestinationMediaResponse | None = None
            if cover_task is not None:
                try:
                    resolved_cover = await asyncio.wait_for(cover_task, timeout=4.0)
                except (TimeoutError, Exception) as exc:
                    cover_task.cancel()
                    logger.warning("generation_cover_resolve_skipped", error=str(exc))

            async with self._session_factory() as session:
                if await self._is_canceled(session, job_id):
                    return
                trip = await session.get(Trip, trip_id)
                job = await session.get(GenerationJob, job_id)
                now = datetime.now(tz=UTC)
                if trip is not None:
                    trip.total_cost = total_cost
                    if resolved_cover is not None:
                        trip.cover_image_url = resolved_cover.cover_image_url
                        trip.thumb_image_url = resolved_cover.thumb_image_url
                    trip.status = TripStatus.READY.value
                if job is not None:
                    job.status = JobStatus.SUCCEEDED.value
                    job.stage = JobStage.BUDGET.value
                    job.finished_at = now
                session.add(
                    GenerationJobEvent(
                        job_id=job_id,
                        event_type="done",
                        payload={"trip_id": str(trip_id), "total_cost": total_cost},
                    )
                )
                await session.commit()
        except Exception:
            logger.exception("generation_job_failed", job_id=str(job_id))
            await self._mark_failed(
                job_id=job_id,
                trip_id=trip_id,
                error_code=ErrorCode.LLM_TIMEOUT,
                message="AI 规划响应超时，请稍后重试",
            )

    async def _resolve_cover_isolated(
        self,
        *,
        destination: str,
        landmark_hint: str | None,
    ) -> DestinationMediaResponse | None:
        """Resolve dual-size destination cover in an isolated DB session (best-effort)."""
        if self._maps is None or self._media_store is None:
            return None
        try:
            async with self._session_factory() as session:
                svc = MediaService(
                    session=session,
                    maps_provider=self._maps,
                    media_store=self._media_store,
                )
                return await svc.resolve_destination_cover(
                    destination=destination,
                    landmark_hint=landmark_hint,
                )
        except Exception as exc:
            logger.warning("cover_resolve_isolated_failed", destination=destination, error=str(exc))
            return None

    async def _run_day_with_context(
        self,
        *,
        request_summary: str,
        day_outline: DayOutline,
        semaphore: asyncio.Semaphore,
    ) -> tuple[DayOutline, tuple[DayDraft, LlmResponse, int] | Exception]:
        try:
            result = await self.generate_single_day(
                request_summary=request_summary,
                day_outline=day_outline,
                semaphore=semaphore,
            )
            return day_outline, result
        except Exception as exc:
            return day_outline, exc

    async def _lookup_poi_isolated(
        self,
        *,
        verifier: PoiVerifier,
        city: str,
        title: str,
        is_domestic: bool,
    ) -> tuple[str, PoiResult]:
        """Verify a single POI title with its own DB session and parenthetical retry fallback."""
        async with self._session_factory() as session:
            result = await verifier.lookup_poi(
                session=session,
                city=city,
                query=title,
                is_domestic=is_domestic,
            )
            if not result.found:
                simplified = _strip_parenthetical_note(title)
                if simplified and simplified != title:
                    result = await verifier.lookup_poi(
                        session=session,
                        city=city,
                        query=simplified,
                        is_domestic=is_domestic,
                    )
            return title, result

    async def _estimate_pair_transit(
        self,
        *,
        verifier: PoiVerifier,
        node_id: UUID,
        origin: tuple[float, float],
        destination: tuple[float, float],
    ) -> tuple[UUID, TransitEstimate]:
        est = await verifier.estimate_transit(origin=origin, destination=destination)
        return node_id, est

    async def _verify_pois_and_transits(
        self,
        *,
        verifier: PoiVerifier,
        job_id: UUID,
        trip_id: UUID,
        destination: str,
    ) -> None:
        """Run stage-3 POI verification (domestic only) and stage-4 adjacent transit estimation."""
        async with self._session_factory() as session:
            if await self._is_canceled(session, job_id):
                return
            stmt = (
                select(Trip)
                .where(Trip.id == trip_id)
                .options(selectinload(Trip.days).selectinload(TripDay.nodes))
            )
            trip = (await session.execute(stmt)).scalar_one_or_none()
            if trip is None or not trip.is_domestic:
                return
            unique_titles: list[str] = list(
                dict.fromkeys(
                    node.title
                    for day in trip.days
                    if day.status == "ready"
                    for node in day.nodes
                    if node.category != "transit"
                )
            )

        if not unique_titles:
            return

        await self._emit_stage(job_id, JobStage.VERIFY, "正在通过高德地图核验景点坐标与地址")
        city = _extract_amap_city(destination)
        lookup_pairs = await asyncio.gather(
            *[
                self._lookup_poi_isolated(
                    verifier=verifier,
                    city=city,
                    title=title,
                    is_domestic=True,
                )
                for title in unique_titles
            ]
        )
        poi_map: dict[str, PoiResult] = dict(lookup_pairs)

        transit_pairs: list[tuple[UUID, tuple[float, float], tuple[float, float]]] = []
        async with self._session_factory() as session:
            if await self._is_canceled(session, job_id):
                return
            stmt = (
                select(Trip)
                .where(Trip.id == trip_id)
                .options(selectinload(Trip.days).selectinload(TripDay.nodes))
            )
            trip = (await session.execute(stmt)).scalar_one_or_none()
            if trip is None:
                return

            for day in trip.days:
                if day.status != "ready":
                    continue
                ordered = sorted(day.nodes, key=lambda n: n.position)
                for node in ordered:
                    poi = poi_map.get(node.title)
                    if poi is not None and poi.found:
                        node.poi_id = poi.poi_id
                        node.lat = poi.lat
                        node.lng = poi.lng
                        node.verified = True
                for idx in range(len(ordered) - 1):
                    curr_node = ordered[idx]
                    next_node = ordered[idx + 1]
                    if (
                        curr_node.lat is not None
                        and curr_node.lng is not None
                        and next_node.lat is not None
                        and next_node.lng is not None
                    ):
                        transit_pairs.append(
                            (
                                curr_node.id,
                                (curr_node.lat, curr_node.lng),
                                (next_node.lat, next_node.lng),
                            )
                        )
            await session.commit()

        if not transit_pairs:
            return

        await self._emit_stage(job_id, JobStage.TRANSIT, "正在计算相邻点位步行与驾车耗时")
        transit_results = await asyncio.gather(
            *[
                self._estimate_pair_transit(
                    verifier=verifier,
                    node_id=nid,
                    origin=orig,
                    destination=dest,
                )
                for nid, orig, dest in transit_pairs
            ]
        )
        transit_map: dict[UUID, TransitEstimate] = dict(transit_results)

        async with self._session_factory() as session:
            if await self._is_canceled(session, job_id):
                return
            stmt = (
                select(Trip)
                .where(Trip.id == trip_id)
                .options(selectinload(Trip.days).selectinload(TripDay.nodes))
            )
            trip = (await session.execute(stmt)).scalar_one_or_none()
            if trip is None:
                return
            for day in trip.days:
                if day.status != "ready":
                    continue
                total_min = 0
                for node in day.nodes:
                    est = transit_map.get(node.id)
                    if est is not None:
                        node.transit_to_next = est.summary
                        node.transit_estimated = est.estimated
                        total_min += est.duration_min
                if total_min > 0:
                    day.distance_note = f"顺路衔接 · 全天交通约 {total_min} 分钟"
            await session.commit()

    async def _emit_stage(self, job_id: UUID, stage: JobStage, message: str) -> None:
        async with self._session_factory() as session:
            job = await session.get(GenerationJob, job_id)
            if job is None or job.status != JobStatus.RUNNING.value:
                return
            job.stage = stage.value
            session.add(
                GenerationJobEvent(
                    job_id=job_id,
                    event_type="stage",
                    payload={"stage": stage.value, "message": message},
                )
            )
            await session.commit()

    async def _mark_failed(
        self,
        *,
        job_id: UUID,
        trip_id: UUID,
        error_code: ErrorCode,
        message: str,
    ) -> None:
        async with self._session_factory() as session:
            now = datetime.now(tz=UTC)
            job = await session.get(GenerationJob, job_id)
            trip = await session.get(Trip, trip_id)
            if job is not None and job.status == JobStatus.RUNNING.value:
                job.status = JobStatus.FAILED.value
                job.error_code = error_code.value
                job.finished_at = now
            if trip is not None and trip.status == TripStatus.GENERATING.value:
                trip.status = TripStatus.FAILED.value
            payload: dict[str, Any] = {
                "code": error_code.value,
                "message": message,
                "retryable": True,
            }
            session.add(
                GenerationJobEvent(
                    job_id=job_id,
                    event_type="error",
                    payload=payload,
                )
            )
            await session.commit()

    @staticmethod
    async def _is_canceled(session: AsyncSession, job_id: UUID) -> bool:
        result = await session.execute(
            select(GenerationJob.status).where(GenerationJob.id == job_id)
        )
        return result.scalar_one_or_none() == JobStatus.CANCELED.value
