"""Trip CRUD, soft-delete/restore, and plain-text itinerary export service."""

from __future__ import annotations

from datetime import UTC, datetime, time, timedelta
from typing import Any
from uuid import UUID

from fastapi import status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.core.errors import AppError, ErrorCode
from app.db.models import Trip, TripDay, TripNode
from app.domain.models import InputSource, NodeAlternative, NodeCategory, TripStatus
from app.providers.media.base import MediaStoreProvider
from app.schemas.trips import (
    NodeCreateRequest,
    NodePatchRequest,
    TripDayResponse,
    TripDetailResponse,
    TripNodeResponse,
    TripSummaryResponse,
)

_RESTORE_WINDOW_DAYS = 30

_CATEGORY_LABELS: dict[NodeCategory, str] = {
    NodeCategory.SIGHT: "景点",
    NodeCategory.FOOD: "美食",
    NodeCategory.TRANSIT: "交通",
    NodeCategory.STAY: "住宿",
}


def _to_node_response(node: TripNode) -> TripNodeResponse:
    alternatives = [NodeAlternative.model_validate(item) for item in (node.alternatives or [])]
    return TripNodeResponse(
        id=node.id,
        position=node.position,
        start_time=node.start_time.strftime("%H:%M"),
        category=NodeCategory(node.category),
        title=node.title,
        area=node.area,
        description=node.description,
        duration_min=node.duration_min,
        cost=node.cost,
        transit_to_next=node.transit_to_next,
        transit_estimated=node.transit_estimated,
        note=node.note,
        poi_id=node.poi_id,
        lat=node.lat,
        lng=node.lng,
        verified=node.verified,
        user_modified=node.user_modified,
        alternatives=alternatives,
    )


def _to_day_response(day: TripDay) -> TripDayResponse:
    sorted_nodes = sorted(day.nodes, key=lambda n: n.position)
    return TripDayResponse(
        id=day.id,
        day_num=day.day_num,
        title=day.title,
        area=day.area,
        pace_note=day.pace_note,
        distance_note=day.distance_note,
        status=day.status,
        nodes=[_to_node_response(n) for n in sorted_nodes],
    )


def _resolve_cover_urls(
    trip: Trip,
    media_store: MediaStoreProvider | None = None,
) -> tuple[str | None, str | None]:
    if trip.cover_image_url or trip.thumb_image_url:
        return trip.cover_image_url, trip.thumb_image_url
    if media_store is not None:
        curated = media_store.find_curated(trip.destination)
        if curated is not None:
            return curated.hero_url, curated.thumb_url
    return None, None


def _to_summary_response(
    trip: Trip,
    media_store: MediaStoreProvider | None = None,
) -> TripSummaryResponse:
    cover_url, thumb_url = _resolve_cover_urls(trip, media_store)
    return TripSummaryResponse(
        id=trip.id,
        destination=trip.destination,
        start_date=trip.start_date,
        days_count=trip.days_count,
        companions=trip.companions,
        rhythm=trip.rhythm,
        budget=trip.budget,
        total_cost=trip.total_cost,
        is_domestic=trip.is_domestic,
        input_source=InputSource(trip.input_source),
        tagline=trip.tagline,
        cover_image_url=cover_url,
        thumb_image_url=thumb_url,
        status=TripStatus(trip.status),
        version=trip.version,
        created_at=trip.created_at,
    )


def _to_detail_response(
    trip: Trip,
    media_store: MediaStoreProvider | None = None,
) -> TripDetailResponse:
    sorted_days = sorted(trip.days, key=lambda d: d.day_num)
    cover_url, thumb_url = _resolve_cover_urls(trip, media_store)
    return TripDetailResponse(
        id=trip.id,
        destination=trip.destination,
        start_date=trip.start_date,
        days_count=trip.days_count,
        companions=trip.companions,
        rhythm=trip.rhythm,
        budget=trip.budget,
        total_cost=trip.total_cost,
        is_domestic=trip.is_domestic,
        input_source=InputSource(trip.input_source),
        tagline=trip.tagline,
        cover_image_url=cover_url,
        thumb_image_url=thumb_url,
        status=TripStatus(trip.status),
        version=trip.version,
        created_at=trip.created_at,
        styles=list(trip.styles or []),
        constraints=list(trip.constraints or []),
        raw_input=trip.raw_input,
        days=[_to_day_response(d) for d in sorted_days],
    )


def format_trip_as_text(trip: TripDetailResponse) -> str:
    """Format a TripDetailResponse into a human-readable plain-text itinerary."""
    date_part = trip.start_date.isoformat() if trip.start_date else "出发日期待定"
    lines: list[str] = [
        f"【晴途 QingTu · 行程清单】{trip.destination}（{trip.days_count} 天）",
        f"日期：{date_part} | 同行：{trip.companions} | 节奏：{trip.rhythm}",
        f"目标预算：¥{trip.budget:,} | 预估总花费：¥{trip.total_cost:,}（参考价）",
    ]
    if trip.tagline:
        lines.append(f"亮点：{trip.tagline}")
    lines.append("")

    for day in trip.days:
        lines.append(f"=== Day {day.day_num}：{day.title} ===")
        if day.pace_note:
            lines.append(f"节奏：{day.pace_note}")
        if day.distance_note:
            lines.append(f"动线：{day.distance_note}")
        for node in day.nodes:
            cat_label = _CATEGORY_LABELS.get(node.category, node.category.value)
            verify_tag = "" if node.verified else " [AI推荐，请核实]"
            cost_part = f" · 参考 ¥{node.cost}" if node.cost > 0 else " · 免费/不含"
            lines.append(f"- {node.start_time} [{cat_label}] {node.title}{verify_tag}{cost_part}")
            if node.description:
                lines.append(f"  {node.description}")
            if node.note:
                lines.append(f"  备注：{node.note}")
            if node.transit_to_next:
                est_tag = "（估算）" if node.transit_estimated else ""
                lines.append(f"  ↓ 衔接：{node.transit_to_next}{est_tag}")
        lines.append("")

    lines.append("提示：票价、餐饮及营业时间均为参考值，出行前请以实际为准。")
    return "\n".join(lines).strip() + "\n"


def parse_hhmm_strict(raw: str) -> time:
    """Parse HH:MM string into datetime.time or raise 422 VALIDATION_ERROR."""
    parts = raw.strip().split(":")
    if len(parts) != 2:
        raise AppError(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            code=ErrorCode.VALIDATION_ERROR,
            message="时间格式需为 HH:MM（例如 10:30）",
        )
    try:
        hour, minute = int(parts[0]), int(parts[1])
        return time(hour=hour, minute=minute)
    except ValueError as exc:
        raise AppError(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            code=ErrorCode.VALIDATION_ERROR,
            message="时间格式不合法，请使用 00:00–23:59",
        ) from exc


def parse_if_match_version(if_match: str) -> int:
    """Parse integer trip version from If-Match header (accepts '3' or '\"3\"')."""
    cleaned = if_match.strip().strip('"')
    if not cleaned.isdigit() or int(cleaned) < 1:
        raise AppError(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            code=ErrorCode.VALIDATION_ERROR,
            message="If-Match 版本号格式无效",
        )
    return int(cleaned)


class TripService:
    """Handles active trip queries, soft delete/restore, and text export."""

    def __init__(
        self,
        session: AsyncSession,
        media_store: MediaStoreProvider | None = None,
    ) -> None:
        self._session = session
        self._media_store = media_store

    async def list_trips(self, *, user_id: UUID) -> list[TripSummaryResponse]:
        """Return active trips for the user ordered by newest first."""
        stmt = (
            select(Trip)
            .where(Trip.user_id == user_id, Trip.deleted_at.is_(None))
            .order_by(Trip.created_at.desc())
        )
        result = await self._session.execute(stmt)
        trips = result.scalars().all()
        return [_to_summary_response(t, self._media_store) for t in trips]

    async def get_trip(self, *, user_id: UUID, trip_id: UUID) -> TripDetailResponse:
        """Load full trip detail including days and nodes via selectinload."""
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
        return _to_detail_response(trip, self._media_store)

    async def soft_delete_trip(self, *, user_id: UUID, trip_id: UUID) -> None:
        """Mark trip as soft-deleted so it can be restored within 30 days."""
        stmt = select(Trip).where(
            Trip.id == trip_id,
            Trip.user_id == user_id,
            Trip.deleted_at.is_(None),
        )
        result = await self._session.execute(stmt)
        trip = result.scalar_one_or_none()
        if trip is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="未找到该行程或已被删除",
            )
        trip.deleted_at = datetime.now(tz=UTC)
        await self._session.commit()

    async def restore_trip(self, *, user_id: UUID, trip_id: UUID) -> TripSummaryResponse:
        """Restore a soft-deleted trip within the 30-day recovery window."""
        cutoff = datetime.now(tz=UTC) - timedelta(days=_RESTORE_WINDOW_DAYS)
        stmt = select(Trip).where(
            Trip.id == trip_id,
            Trip.user_id == user_id,
            Trip.deleted_at.is_not(None),
            Trip.deleted_at >= cutoff,
        )
        result = await self._session.execute(stmt)
        trip = result.scalar_one_or_none()
        if trip is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="该行程不存在或已超过 30 天恢复期",
            )
        trip.deleted_at = None
        await self._session.commit()
        return _to_summary_response(trip, self._media_store)

    async def export_trip_text(self, *, user_id: UUID, trip_id: UUID) -> str:
        """Export full itinerary as plain text."""
        detail = await self.get_trip(user_id=user_id, trip_id=trip_id)
        return format_trip_as_text(detail)

    async def update_node(
        self,
        *,
        user_id: UUID,
        trip_id: UUID,
        node_id: UUID,
        expected_version: int,
        patch: NodePatchRequest,
    ) -> TripDetailResponse:
        """Update node fields or swap with an alternative under If-Match version lock."""
        trip = await self._load_trip_for_mutation(
            user_id=user_id,
            trip_id=trip_id,
            expected_version=expected_version,
        )
        node = self._find_node(trip, node_id)

        if patch.replace_with_alternative_index is not None:
            alts = list(node.alternatives or [])
            idx = patch.replace_with_alternative_index
            if idx < 0 or idx >= len(alts):
                raise AppError(
                    status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                    code=ErrorCode.VALIDATION_ERROR,
                    message="备选方案索引超出范围",
                )
            chosen = NodeAlternative.model_validate(alts.pop(idx))
            previous_as_alt = NodeAlternative(
                title=node.title,
                category=NodeCategory(node.category),
                description=node.description,
                duration_min=node.duration_min,
                cost=node.cost,
            )
            alts.append(previous_as_alt.model_dump(mode="json"))
            node.title = chosen.title
            node.category = chosen.category.value
            node.description = chosen.description
            node.duration_min = chosen.duration_min
            node.cost = chosen.cost
            node.alternatives = alts
            node.verified = False

        if patch.start_time is not None:
            node.start_time = parse_hhmm_strict(patch.start_time)
        if patch.cost is not None:
            node.cost = patch.cost
        if patch.note is not None:
            node.note = patch.note

        node.user_modified = True
        self._recompute_total_cost_and_bump_version(trip)
        await self._session.commit()
        return _to_detail_response(trip, self._media_store)

    async def create_node(
        self,
        *,
        user_id: UUID,
        trip_id: UUID,
        day_num: int,
        expected_version: int,
        payload: NodeCreateRequest,
    ) -> TripDetailResponse:
        """Append a custom user node to the target day."""
        trip = await self._load_trip_for_mutation(
            user_id=user_id,
            trip_id=trip_id,
            expected_version=expected_version,
        )
        day = self._find_day(trip, day_num)
        next_pos = max((n.position for n in day.nodes), default=-1) + 1
        new_node = TripNode(
            day_id=day.id,
            position=next_pos,
            start_time=parse_hhmm_strict(payload.start_time),
            category=payload.category.value,
            title=payload.title,
            description=payload.description,
            duration_min=payload.duration_min,
            cost=payload.cost,
            note=payload.note,
            verified=False,
            user_modified=True,
            alternatives=[],
        )
        day.nodes.append(new_node)
        await self._session.flush()
        self._recompute_total_cost_and_bump_version(trip)
        await self._session.commit()
        return _to_detail_response(trip, self._media_store)

    async def delete_node(
        self,
        *,
        user_id: UUID,
        trip_id: UUID,
        node_id: UUID,
        expected_version: int,
    ) -> TripDetailResponse:
        """Delete a node while enforcing PRD F-07-11 (at least 1 node per day)."""
        trip = await self._load_trip_for_mutation(
            user_id=user_id,
            trip_id=trip_id,
            expected_version=expected_version,
        )
        target_day: TripDay | None = None
        target_node: TripNode | None = None
        for day in trip.days:
            for node in day.nodes:
                if node.id == node_id:
                    target_day = day
                    target_node = node
                    break

        if target_day is None or target_node is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="未找到该行程节点",
            )
        if len(target_day.nodes) <= 1:
            raise AppError(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                code=ErrorCode.VALIDATION_ERROR,
                message="每天至少需要保留 1 个行程节点",
            )

        target_day.nodes.remove(target_node)
        await self._session.delete(target_node)
        for idx, remaining in enumerate(sorted(target_day.nodes, key=lambda n: n.position)):
            remaining.position = idx

        self._recompute_total_cost_and_bump_version(trip)
        await self._session.commit()
        return _to_detail_response(trip, self._media_store)

    async def reorder_day_nodes(
        self,
        *,
        user_id: UUID,
        trip_id: UUID,
        day_num: int,
        expected_version: int,
        node_ids: list[UUID],
    ) -> TripDetailResponse:
        """Reorder all nodes in a day atomically using deferrable unique constraint."""
        trip = await self._load_trip_for_mutation(
            user_id=user_id,
            trip_id=trip_id,
            expected_version=expected_version,
        )
        day = self._find_day(trip, day_num)
        existing_map = {n.id: n for n in day.nodes}
        if len(node_ids) != len(existing_map) or set(node_ids) != set(existing_map.keys()):
            raise AppError(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                code=ErrorCode.VALIDATION_ERROR,
                message="调序节点列表必须与当天现有节点完全一致",
            )

        for idx, nid in enumerate(node_ids):
            existing_map[nid].position = idx

        trip.version += 1
        await self._session.commit()
        return _to_detail_response(trip, self._media_store)

    async def shuffle_day(
        self,
        *,
        user_id: UUID,
        trip_id: UUID,
        day_num: int,
        expected_version: int,
    ) -> TripDetailResponse:
        """Swap non-user-modified nodes in a day with their first alternative suggestion."""
        trip = await self._load_trip_for_mutation(
            user_id=user_id,
            trip_id=trip_id,
            expected_version=expected_version,
        )
        day = self._find_day(trip, day_num)
        for node in day.nodes:
            if node.user_modified or not node.alternatives:
                continue
            alts: list[dict[str, Any]] = list(node.alternatives)
            chosen = NodeAlternative.model_validate(alts.pop(0))
            alts.append(
                NodeAlternative(
                    title=node.title,
                    category=NodeCategory(node.category),
                    description=node.description,
                    duration_min=node.duration_min,
                    cost=node.cost,
                ).model_dump(mode="json")
            )
            node.title = chosen.title
            node.category = chosen.category.value
            node.description = chosen.description
            node.duration_min = chosen.duration_min
            node.cost = chosen.cost
            node.alternatives = alts
            node.verified = False

        self._recompute_total_cost_and_bump_version(trip)
        await self._session.commit()
        return _to_detail_response(trip, self._media_store)

    async def _load_trip_for_mutation(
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

    @staticmethod
    def _find_node(trip: Trip, node_id: UUID) -> TripNode:
        for day in trip.days:
            for node in day.nodes:
                if node.id == node_id:
                    return node
        raise AppError(
            status_code=status.HTTP_404_NOT_FOUND,
            code=ErrorCode.NOT_FOUND,
            message="未找到该行程节点",
        )

    @staticmethod
    def _recompute_total_cost_and_bump_version(trip: Trip) -> None:
        trip.total_cost = sum(node.cost for day in trip.days for node in day.nodes)
        trip.version += 1
