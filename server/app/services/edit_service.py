"""AI local itinerary edit service (incremental ops) with persisted undo snapshots."""

from __future__ import annotations

import json
from datetime import UTC, datetime, timedelta
from typing import Any, Literal
from uuid import UUID

from fastapi import status
from pydantic import BaseModel, ConfigDict, Field, ValidationError
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.core.config import Settings
from app.core.errors import AppError, ErrorCode
from app.db.models import AiCall, Trip, TripDay, TripEditSnapshot, TripNode
from app.domain.models import NodeDraft
from app.providers.llm.base import LlmProvider
from app.schemas.trips import AiEditResponse, TripDetailResponse
from app.services.generation.prompts import (
    AI_EDIT_PROMPT_VERSION,
    AI_EDIT_SYSTEM_PROMPT,
    build_ai_edit_user_prompt,
)
from app.services.trip_service import (
    _to_day_response,
    _to_detail_response,
    parse_hhmm_strict,
)

_MAX_SCHEMA_RETRIES = 2
_UNDO_TTL_HOURS = 24


class AiEditOp(BaseModel):
    """Single atomic edit operation returned by LLM tool calling."""

    model_config = ConfigDict(extra="forbid")

    op: Literal["add_node", "replace_node", "move_node", "remove_node", "update_node"]
    node_id: str | None = None
    after: str | None = None
    to_index: int | None = Field(default=None, ge=0)
    node: NodeDraft | None = None
    fields: dict[str, Any] = Field(default_factory=dict)


class AiEditOpsPayload(BaseModel):
    """Container for LLM incremental edit ops."""

    model_config = ConfigDict(extra="forbid")

    ops: list[AiEditOp] = Field(min_length=1, max_length=10)


def _snapshot_day(day: TripDay) -> dict[str, Any]:
    """Serialize day + sorted nodes into JSON-safe snapshot for trip_edit_snapshots."""
    sorted_nodes = sorted(day.nodes, key=lambda n: n.position)
    return {
        "day": {
            "id": str(day.id),
            "day_num": day.day_num,
            "title": day.title,
            "area": day.area,
            "pace_note": day.pace_note,
            "distance_note": day.distance_note,
        },
        "nodes": [
            {
                "id": str(n.id),
                "position": n.position,
                "start_time": n.start_time.strftime("%H:%M"),
                "category": n.category,
                "title": n.title,
                "area": n.area,
                "description": n.description,
                "duration_min": n.duration_min,
                "cost": n.cost,
                "transit_to_next": n.transit_to_next,
                "transit_estimated": n.transit_estimated,
                "note": n.note,
                "poi_id": n.poi_id,
                "lat": n.lat,
                "lng": n.lng,
                "verified": n.verified,
                "user_modified": n.user_modified,
                "alternatives": list(n.alternatives or []),
            }
            for n in sorted_nodes
        ],
    }


def apply_ops_to_day(
    *,
    day: TripDay,
    ops: list[AiEditOp],
    instruction: str,
) -> list[TripNode]:
    """Apply incremental ops to day.nodes while protecting user_modified nodes and >=1 invariant.

    Returns any TripNode instances removed so the caller can delete them from the session.
    """
    nodes = sorted(day.nodes, key=lambda n: n.position)
    removed: list[TripNode] = []

    for op in ops:
        if op.op == "add_node" and op.node is not None:
            new_node = TripNode(
                day_id=day.id,
                position=len(nodes),
                start_time=parse_hhmm_strict(op.node.time),
                category=op.node.category.value,
                title=op.node.title,
                area=op.node.area or day.area,
                description=op.node.desc,
                duration_min=op.node.duration_min,
                cost=op.node.cost,
                verified=False,
                user_modified=False,
                alternatives=[alt.model_dump(mode="json") for alt in op.node.alternatives],
            )
            insert_idx = len(nodes)
            if op.after:
                for idx, existing in enumerate(nodes):
                    if str(existing.id) == op.after:
                        insert_idx = idx + 1
                        break
            nodes.insert(insert_idx, new_node)
            day.nodes.append(new_node)

        elif op.op == "replace_node" and op.node_id and op.node is not None:
            for existing in nodes:
                if str(existing.id) == op.node_id:
                    if existing.user_modified and existing.title not in instruction:
                        break
                    existing.start_time = parse_hhmm_strict(op.node.time)
                    existing.category = op.node.category.value
                    existing.title = op.node.title
                    existing.area = op.node.area or day.area
                    existing.description = op.node.desc
                    existing.duration_min = op.node.duration_min
                    existing.cost = op.node.cost
                    existing.verified = False
                    existing.alternatives = [
                        alt.model_dump(mode="json") for alt in op.node.alternatives
                    ]
                    break

        elif op.op == "remove_node" and op.node_id:
            if len(nodes) <= 1:
                continue
            for idx, existing in enumerate(nodes):
                if str(existing.id) == op.node_id:
                    if existing.user_modified and existing.title not in instruction:
                        break
                    nodes.pop(idx)
                    day.nodes.remove(existing)
                    removed.append(existing)
                    break

        elif op.op == "move_node" and op.node_id and op.to_index is not None:
            for idx, existing in enumerate(nodes):
                if str(existing.id) == op.node_id:
                    moved = nodes.pop(idx)
                    bounded = max(0, min(len(nodes), op.to_index))
                    nodes.insert(bounded, moved)
                    break

        elif op.op == "update_node" and op.node_id and op.fields:
            for existing in nodes:
                if str(existing.id) == op.node_id:
                    if isinstance(op.fields.get("time"), str):
                        existing.start_time = parse_hhmm_strict(str(op.fields["time"]))
                    if isinstance(op.fields.get("cost"), int) and op.fields["cost"] >= 0:
                        existing.cost = int(op.fields["cost"])
                    if isinstance(op.fields.get("note"), str):
                        existing.note = str(op.fields["note"])
                    break

    for pos, node in enumerate(nodes):
        node.position = pos

    return removed


class EditService:
    """Applies AI local edits with persisted undo_token snapshots and optimistic locking."""

    def __init__(
        self,
        *,
        session: AsyncSession,
        llm_provider: LlmProvider,
        settings: Settings,
    ) -> None:
        self._session = session
        self._llm = llm_provider
        self._settings = settings

    async def apply_ai_edit(
        self,
        *,
        user_id: UUID,
        trip_id: UUID,
        day_num: int,
        instruction: str,
        expected_version: int,
    ) -> AiEditResponse:
        """Run minimal-context LLM local edit, persist undo snapshot, and increment version."""
        trip = await self._load_trip_checked(
            user_id=user_id,
            trip_id=trip_id,
            expected_version=expected_version,
        )
        day = self._find_day(trip, day_num)
        before_snapshot = _snapshot_day(day)

        trip_summary = f"{trip.destination} | {trip.days_count} 天 | 预算 {trip.budget} 元 | 节奏 {trip.rhythm}"
        day_context_json = json.dumps(before_snapshot["nodes"], ensure_ascii=False)

        ops_payload, retries = await self._invoke_llm_for_ops(
            user_id=user_id,
            trip_id=trip.id,
            trip_summary=trip_summary,
            day_context_json=day_context_json,
            instruction=instruction,
        )

        removed_nodes = apply_ops_to_day(day=day, ops=ops_payload.ops, instruction=instruction)
        for rem in removed_nodes:
            await self._session.delete(rem)

        base_version = trip.version
        trip.version = base_version + 1
        trip.total_cost = sum(n.cost for d in trip.days for n in d.nodes)

        snapshot = TripEditSnapshot(
            trip_id=trip.id,
            day_id=day.id,
            base_version=base_version,
            applied_version=trip.version,
            instruction=instruction,
            snapshot_payload=before_snapshot,
            ops_payload=[op.model_dump(mode="json") for op in ops_payload.ops],
            expires_at=datetime.now(tz=UTC) + timedelta(hours=_UNDO_TTL_HOURS),
        )
        self._session.add(snapshot)
        await self._session.flush()
        await self._session.commit()

        _ = retries
        return AiEditResponse(
            version=trip.version,
            undo_token=str(snapshot.id),
            day=_to_day_response(day),
        )

    async def undo_edit(
        self,
        *,
        user_id: UUID,
        trip_id: UUID,
        expected_version: int,
        undo_token: str,
    ) -> TripDetailResponse:
        """Restore the pre-edit day snapshot if undo_token is valid, unused, and contiguous."""
        trip = await self._load_trip_checked(
            user_id=user_id,
            trip_id=trip_id,
            expected_version=expected_version,
        )
        try:
            snapshot_id = UUID(undo_token)
        except ValueError as exc:
            raise AppError(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                code=ErrorCode.VALIDATION_ERROR,
                message="无效的撤销令牌",
            ) from exc

        now = datetime.now(tz=UTC)
        snap_res = await self._session.execute(
            select(TripEditSnapshot).where(
                TripEditSnapshot.id == snapshot_id,
                TripEditSnapshot.trip_id == trip.id,
                TripEditSnapshot.used_at.is_(None),
                TripEditSnapshot.expires_at > now,
            )
        )
        snapshot = snap_res.scalar_one_or_none()
        if snapshot is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="撤销记录不存在、已使用或已过期",
            )
        if trip.version != snapshot.applied_version:
            raise AppError(
                status_code=status.HTTP_409_CONFLICT,
                code=ErrorCode.VERSION_CONFLICT,
                message="该行程在改写后已发生其他变更，无法撤销",
            )

        day = next((d for d in trip.days if d.id == snapshot.day_id), None)
        if day is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="目标日程不存在",
            )

        for existing in list(day.nodes):
            day.nodes.remove(existing)
            await self._session.delete(existing)
        await self._session.flush()

        for raw_node in snapshot.snapshot_payload.get("nodes", []):
            restored = TripNode(
                day_id=day.id,
                position=int(raw_node["position"]),
                start_time=parse_hhmm_strict(str(raw_node["start_time"])),
                category=str(raw_node["category"]),
                title=str(raw_node["title"]),
                area=raw_node.get("area"),
                description=raw_node.get("description"),
                duration_min=raw_node.get("duration_min"),
                cost=int(raw_node.get("cost", 0)),
                transit_to_next=raw_node.get("transit_to_next"),
                transit_estimated=bool(raw_node.get("transit_estimated", False)),
                note=raw_node.get("note"),
                poi_id=raw_node.get("poi_id"),
                lat=raw_node.get("lat"),
                lng=raw_node.get("lng"),
                verified=bool(raw_node.get("verified", False)),
                user_modified=bool(raw_node.get("user_modified", False)),
                alternatives=list(raw_node.get("alternatives", [])),
            )
            day.nodes.append(restored)

        snapshot.used_at = now
        trip.version += 1
        trip.total_cost = sum(n.cost for d in trip.days for n in d.nodes)
        await self._session.commit()
        return _to_detail_response(trip)

    async def _invoke_llm_for_ops(
        self,
        *,
        user_id: UUID,
        trip_id: UUID,
        trip_summary: str,
        day_context_json: str,
        instruction: str,
    ) -> tuple[AiEditOpsPayload, int]:
        last_error: str | None = None
        for attempt in range(_MAX_SCHEMA_RETRIES + 1):
            user_prompt = build_ai_edit_user_prompt(
                trip_summary=trip_summary,
                day_context_json=day_context_json,
                instruction=instruction,
                validation_error=last_error,
            )
            try:
                resp = await self._llm.complete_json(
                    system_prompt=AI_EDIT_SYSTEM_PROMPT,
                    user_prompt=user_prompt,
                    model=self._settings.llm_main_model,
                    timeout_seconds=15.0,
                )
            except Exception as exc:
                self._session.add(
                    AiCall(
                        user_id=user_id,
                        trip_id=trip_id,
                        kind="edit",
                        provider=self._settings.llm_provider,
                        model=self._settings.llm_main_model,
                        prompt_version=AI_EDIT_PROMPT_VERSION,
                        retries=attempt,
                        ok=False,
                        error_code=ErrorCode.LLM_TIMEOUT.value,
                    )
                )
                await self._session.commit()
                raise AppError(
                    status_code=status.HTTP_502_BAD_GATEWAY,
                    code=ErrorCode.LLM_TIMEOUT,
                    message="AI 局部改写超时，请稍后重试",
                ) from exc

            try:
                ops = AiEditOpsPayload.model_validate_json(resp.content)
            except (ValidationError, ValueError) as exc:
                last_error = str(exc)[:300]
                if attempt == _MAX_SCHEMA_RETRIES:
                    self._session.add(
                        AiCall(
                            user_id=user_id,
                            trip_id=trip_id,
                            kind="edit",
                            provider=resp.provider,
                            model=resp.model,
                            prompt_version=AI_EDIT_PROMPT_VERSION,
                            input_tokens=resp.input_tokens,
                            output_tokens=resp.output_tokens,
                            latency_ms=resp.latency_ms,
                            retries=attempt,
                            ok=False,
                            error_code=ErrorCode.LLM_INVALID_OUTPUT.value,
                        )
                    )
                    await self._session.commit()
                    raise AppError(
                        status_code=status.HTTP_502_BAD_GATEWAY,
                        code=ErrorCode.LLM_INVALID_OUTPUT,
                        message="AI 改写结果格式异常，请换种说法重试",
                    ) from exc
                continue

            self._session.add(
                AiCall(
                    user_id=user_id,
                    trip_id=trip_id,
                    kind="edit",
                    provider=resp.provider,
                    model=resp.model,
                    prompt_version=AI_EDIT_PROMPT_VERSION,
                    input_tokens=resp.input_tokens,
                    output_tokens=resp.output_tokens,
                    latency_ms=resp.latency_ms,
                    retries=attempt,
                    ok=True,
                )
            )
            return ops, attempt

        raise AppError(
            status_code=status.HTTP_502_BAD_GATEWAY,
            code=ErrorCode.LLM_INVALID_OUTPUT,
            message="AI 改写失败，请重试",
        )

    async def _load_trip_checked(
        self,
        *,
        user_id: UUID,
        trip_id: UUID,
        expected_version: int,
    ) -> Trip:
        stmt = (
            select(Trip)
            .where(Trip.id == trip_id, Trip.user_id == user_id, Trip.deleted_at.is_(None))
            .options(selectinload(Trip.days).selectinload(TripDay.nodes))
        )
        result = await self._session.execute(stmt)
        trip = result.scalar_one_or_none()
        if trip is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="未找到该行程或已被删除",
            )
        if trip.version != expected_version:
            raise AppError(
                status_code=status.HTTP_409_CONFLICT,
                code=ErrorCode.VERSION_CONFLICT,
                message="行程已在其他地方更新，请刷新后重试",
            )
        return trip

    @staticmethod
    def _find_day(trip: Trip, day_num: int) -> TripDay:
        for day in trip.days:
            if day.day_num == day_num:
                return day
        raise AppError(
            status_code=status.HTTP_404_NOT_FOUND,
            code=ErrorCode.NOT_FOUND,
            message=f"未找到第 {day_num} 天日程",
        )
