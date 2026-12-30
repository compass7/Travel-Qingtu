"""Tests for /v1/trips CRUD, soft-delete/restore, and plain-text itinerary export."""

from __future__ import annotations

from datetime import UTC, date, datetime
from uuid import UUID, uuid4

import httpx
import pytest
from fastapi import status

from app.api.deps import get_current_user_id, get_trip_service
from app.core.errors import AppError, ErrorCode
from app.domain.models import InputSource, NodeCategory, TripStatus
from app.main import create_app
from app.schemas.trips import (
    TripDayResponse,
    TripDetailResponse,
    TripNodeResponse,
    TripSummaryResponse,
)
from app.services.trip_service import format_trip_as_text


def _sample_trip_detail(trip_id: UUID) -> TripDetailResponse:
    return TripDetailResponse(
        id=trip_id,
        destination="日本 · 冲绳",
        start_date=date(2026, 5, 1),
        days_count=4,
        companions="情侣双人",
        rhythm="松弛慢游",
        budget=8000,
        total_cost=7260,
        is_domestic=False,
        input_source=InputSource.VOICE,
        tagline="果冻海与海景咖啡的慢节奏海岛假期",
        status=TripStatus.READY,
        version=1,
        created_at=datetime(2026, 12, 16, 12, 0, tzinfo=UTC),
        styles=["自然风光", "咖啡逛店"],
        constraints=["不想早起"],
        raw_input="下个月想和对象去冲绳玩4天，预算8000",
        days=[
            TripDayResponse(
                id=uuid4(),
                day_num=1,
                title="那霸初见与海边日落",
                area="那霸市",
                pace_note="10:30 出发，轻松慢游",
                distance_note="约 6.5 km",
                status="ready",
                nodes=[
                    TripNodeResponse(
                        id=uuid4(),
                        position=0,
                        start_time="11:00",
                        category=NodeCategory.FOOD,
                        title="国际通海鲜丼",
                        area="那霸",
                        description="新鲜刺身盖饭",
                        duration_min=60,
                        cost=180,
                        transit_to_next="步行 10 分钟",
                        transit_estimated=True,
                        note="早点去免排队",
                        verified=False,
                        user_modified=False,
                    )
                ],
            )
        ],
    )


class _InMemoryTripService:
    def __init__(self, initial_trip: TripDetailResponse) -> None:
        self._active: dict[UUID, TripDetailResponse] = {initial_trip.id: initial_trip}
        self._deleted: dict[UUID, TripDetailResponse] = {}

    async def list_trips(self, *, user_id: UUID) -> list[TripSummaryResponse]:
        _ = user_id
        return [
            TripSummaryResponse.model_validate(
                t.model_dump(exclude={"styles", "constraints", "raw_input", "days"})
            )
            for t in self._active.values()
        ]

    async def get_trip(self, *, user_id: UUID, trip_id: UUID) -> TripDetailResponse:
        _ = user_id
        trip = self._active.get(trip_id)
        if trip is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="未找到该行程或已被删除",
            )
        return trip

    async def soft_delete_trip(self, *, user_id: UUID, trip_id: UUID) -> None:
        _ = user_id
        trip = self._active.pop(trip_id, None)
        if trip is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="未找到该行程或已被删除",
            )
        self._deleted[trip_id] = trip

    async def restore_trip(self, *, user_id: UUID, trip_id: UUID) -> TripSummaryResponse:
        _ = user_id
        trip = self._deleted.pop(trip_id, None)
        if trip is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="该行程不存在或已超过 30 天恢复期",
            )
        self._active[trip_id] = trip
        return TripSummaryResponse.model_validate(
            trip.model_dump(exclude={"styles", "constraints", "raw_input", "days"})
        )

    async def export_trip_text(self, *, user_id: UUID, trip_id: UUID) -> str:
        detail = await self.get_trip(user_id=user_id, trip_id=trip_id)
        return format_trip_as_text(detail)


@pytest.mark.asyncio
async def test_trips_list_detail_delete_restore_and_export() -> None:
    trip_id = uuid4()
    user_id = uuid4()
    fake_service = _InMemoryTripService(_sample_trip_detail(trip_id))

    app = create_app()
    app.dependency_overrides[get_current_user_id] = lambda: user_id
    app.dependency_overrides[get_trip_service] = lambda: fake_service

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        # List active trips
        r_list = await client.get("/v1/trips")
        assert r_list.status_code == status.HTTP_200_OK
        items = r_list.json()
        assert len(items) == 1
        assert items[0]["destination"] == "日本 · 冲绳"
        assert items[0]["total_cost"] == 7260

        # Get trip detail
        r_detail = await client.get(f"/v1/trips/{trip_id}")
        assert r_detail.status_code == status.HTTP_200_OK
        assert len(r_detail.json()["days"]) == 1

        # Export plain text
        r_export = await client.get(f"/v1/trips/{trip_id}/export?format=text")
        assert r_export.status_code == status.HTTP_200_OK
        assert r_export.headers["content-type"].startswith("text/plain")
        assert "【晴途 QingTu · 行程清单】日本 · 冲绳" in r_export.text
        assert "[AI推荐，请核实]" in r_export.text
        assert "（估算）" in r_export.text

        # Soft delete -> 204
        r_del = await client.delete(f"/v1/trips/{trip_id}")
        assert r_del.status_code == status.HTTP_204_NO_CONTENT

        # Now hidden from list & 404 on get
        assert (await client.get("/v1/trips")).json() == []
        r_missing = await client.get(f"/v1/trips/{trip_id}")
        assert r_missing.status_code == status.HTTP_404_NOT_FOUND
        assert r_missing.json()["error"]["code"] == ErrorCode.NOT_FOUND

        # Restore -> 200 and back in list
        r_restore = await client.post(f"/v1/trips/{trip_id}/restore")
        assert r_restore.status_code == status.HTTP_200_OK
        assert r_restore.json()["id"] == str(trip_id)
        assert len((await client.get("/v1/trips")).json()) == 1
