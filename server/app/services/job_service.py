"""Async job submission (idempotent), status polling, cancellation, and SSE replay."""

from __future__ import annotations

import asyncio
import json
from collections.abc import AsyncIterator
from datetime import UTC, datetime
from uuid import UUID

from fastapi import status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.core.config import Settings
from app.core.errors import AppError, ErrorCode
from app.db.models import GenerationJob, GenerationJobEvent, Trip, TripDay
from app.domain.models import JobStage, JobStatus, TripStatus
from app.providers.llm.base import LlmProvider
from app.providers.maps.base import MapsProvider
from app.providers.media.base import MediaStoreProvider
from app.schemas.jobs import GenerationJobResponse, TripGenerateRequest, TripGenerateResponse
from app.services.generation.pipeline import GenerationPipeline
from app.services.generation.prompts import GEN_DAY_PROMPT_VERSION
from app.services.quota_service import QuotaService

_BACKGROUND_TASKS: set[asyncio.Task[None]] = set()
_TERMINAL_EVENTS = frozenset({"done", "error"})
_TERMINAL_JOB_STATUSES = frozenset(
    {JobStatus.SUCCEEDED.value, JobStatus.FAILED.value, JobStatus.CANCELED.value}
)

_OVERSEAS_HINTS = ("日本", "冲绳", "京都", "东京", "大阪", "冰岛", "瑞士", "泰国", "韩国", "法国")


def format_sse_frame(*, event_id: int, event_type: str, payload: dict[str, object]) -> str:
    """Format a persisted GenerationJobEvent into a standard SSE wire frame."""
    data = json.dumps(payload, ensure_ascii=False, separators=(",", ":"))
    return f"id: {event_id}\nevent: {event_type}\ndata: {data}\n\n"


def _infer_is_domestic(destination: str) -> bool:
    return not any(hint in destination for hint in _OVERSEAS_HINTS)


class JobService:
    """Manages trip generation job lifecycle and cross-worker SSE event streaming."""

    def __init__(
        self,
        *,
        session: AsyncSession,
        session_factory: async_sessionmaker[AsyncSession],
        quota_service: QuotaService,
        llm_provider: LlmProvider,
        settings: Settings,
        maps_provider: MapsProvider | None = None,
        media_store: MediaStoreProvider | None = None,
    ) -> None:
        self._session = session
        self._session_factory = session_factory
        self._quota = quota_service
        self._llm = llm_provider
        self._settings = settings
        self._maps = maps_provider
        self._media_store = media_store

    async def submit_generation(
        self,
        *,
        user_id: UUID,
        idempotency_key: str,
        req: TripGenerateRequest,
    ) -> TripGenerateResponse:
        """Idempotently create Trip + GenerationJob and start background pipeline."""
        existing = await self._session.execute(
            select(GenerationJob).where(
                GenerationJob.user_id == user_id,
                GenerationJob.idempotency_key == idempotency_key,
            )
        )
        found = existing.scalar_one_or_none()
        if found is not None:
            return TripGenerateResponse(job_id=found.id, trip_id=found.trip_id)

        await self._quota.consume(user_id=user_id, kind="generate")

        trip = Trip(
            user_id=user_id,
            destination=req.destination,
            is_domestic=_infer_is_domestic(req.destination),
            start_date=req.start_date,
            days_count=req.days_count,
            companions=req.companions,
            rhythm=req.rhythm,
            budget=req.budget,
            total_cost=0,
            styles=req.styles,
            constraints=req.constraints,
            input_source=req.input_source.value,
            raw_input=req.raw_input,
            status=TripStatus.GENERATING.value,
            version=1,
        )
        self._session.add(trip)
        await self._session.flush()

        job = GenerationJob(
            trip_id=trip.id,
            user_id=user_id,
            status=JobStatus.RUNNING.value,
            idempotency_key=idempotency_key,
            prompt_version=GEN_DAY_PROMPT_VERSION,
        )
        self._session.add(job)
        await self._session.commit()

        pipeline = GenerationPipeline(
            session_factory=self._session_factory,
            llm_provider=self._llm,
            settings=self._settings,
            maps_provider=self._maps,
            media_store=self._media_store,
        )
        task = asyncio.create_task(
            pipeline.run_job(
                job_id=job.id,
                trip_id=trip.id,
                user_id=user_id,
                req=req,
            )
        )
        _BACKGROUND_TASKS.add(task)
        task.add_done_callback(_BACKGROUND_TASKS.discard)

        return TripGenerateResponse(job_id=job.id, trip_id=trip.id)

    async def get_job(self, *, user_id: UUID, job_id: UUID) -> GenerationJobResponse:
        """Return current job status and sorted completed_days."""
        job = await self._load_user_job(user_id=user_id, job_id=job_id)
        days_res = await self._session.execute(
            select(TripDay.day_num)
            .where(TripDay.trip_id == job.trip_id, TripDay.status == "ready")
            .order_by(TripDay.day_num.asc())
        )
        completed_days = [int(d) for d in days_res.scalars().all()]
        return self._to_job_response(job, completed_days)

    async def cancel_job(self, *, user_id: UUID, job_id: UUID) -> GenerationJobResponse:
        """Cancel a running job and mark the associated trip failed if still generating."""
        job = await self._load_user_job(user_id=user_id, job_id=job_id)
        if job.status == JobStatus.RUNNING.value:
            job.status = JobStatus.CANCELED.value
            job.finished_at = datetime.now(tz=UTC)
            trip = await self._session.get(Trip, job.trip_id)
            if trip is not None and trip.status == TripStatus.GENERATING.value:
                trip.status = TripStatus.FAILED.value
            await self._session.commit()
        return await self.get_job(user_id=user_id, job_id=job_id)

    async def stream_events(
        self,
        *,
        user_id: UUID,
        job_id: UUID,
        last_event_id: int = 0,
        poll_interval_seconds: float = 0.25,
    ) -> AsyncIterator[str]:
        """Replay persisted SSE events after last_event_id and tail until terminal event."""
        await self._load_user_job(user_id=user_id, job_id=job_id)
        cursor = last_event_id

        while True:
            async with self._session_factory() as session:
                ev_res = await session.execute(
                    select(GenerationJobEvent)
                    .where(
                        GenerationJobEvent.job_id == job_id,
                        GenerationJobEvent.id > cursor,
                    )
                    .order_by(GenerationJobEvent.id.asc())
                )
                events = ev_res.scalars().all()
                status_res = await session.execute(
                    select(GenerationJob.status).where(GenerationJob.id == job_id)
                )
                job_status = status_res.scalar_one_or_none()

            for ev in events:
                cursor = ev.id
                yield format_sse_frame(
                    event_id=ev.id,
                    event_type=ev.event_type,
                    payload=ev.payload,
                )
                if ev.event_type in _TERMINAL_EVENTS:
                    return

            if job_status in _TERMINAL_JOB_STATUSES or job_status is None:
                return

            await asyncio.sleep(poll_interval_seconds)

    async def _load_user_job(self, *, user_id: UUID, job_id: UUID) -> GenerationJob:
        result = await self._session.execute(
            select(GenerationJob).where(
                GenerationJob.id == job_id,
                GenerationJob.user_id == user_id,
            )
        )
        job = result.scalar_one_or_none()
        if job is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="未找到该生成任务",
            )
        return job

    @staticmethod
    def _to_job_response(job: GenerationJob, completed_days: list[int]) -> GenerationJobResponse:
        return GenerationJobResponse(
            id=job.id,
            trip_id=job.trip_id,
            status=JobStatus(job.status),
            stage=JobStage(job.stage) if job.stage else None,
            error_code=job.error_code,
            completed_days=completed_days,
        )
