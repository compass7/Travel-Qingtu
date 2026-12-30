"""Tests for Week 4 (POI/transit/budget/node edits), Week 5 (ASR/events/me), Week 6 (AI edit/undo)."""

from __future__ import annotations

import json
from datetime import UTC, datetime, time
from pathlib import Path
from uuid import UUID, uuid4

import httpx
import jsonschema
import pytest
from fastapi import status
from fastapi.testclient import TestClient

from app.api.deps import (
    get_asr_service,
    get_auth_service,
    get_current_user_id,
    get_edit_service,
    get_event_service,
    get_quota_service,
    get_trip_service,
)
from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode
from app.core.security import create_access_token
from app.db.models import TripDay, TripNode
from app.domain.models import InputSource, NodeCategory, NodeDraft, TripStatus
from app.main import create_app
from app.providers.asr.fake import FakeAsrProvider
from app.providers.maps.fake import FakeMapsProvider
from app.schemas.events import AnalyticsEvent
from app.schemas.trips import (
    AiEditResponse,
    NodeCreateRequest,
    NodePatchRequest,
    TripDayResponse,
    TripDetailResponse,
    TripNodeResponse,
)
from app.services.asr_service import AsrService
from app.services.edit_service import AiEditOp, apply_ops_to_day
from app.services.event_service import _sanitize_props
from app.services.generation.budget import compute_budget_summary
from app.services.generation.verifier import PoiVerifier, estimate_straight_line_transit

REPO_ROOT = Path(__file__).resolve().parents[2]
REALTIME_SCHEMA_PATH = REPO_ROOT / "contracts" / "realtime-events.schema.json"


# ---------------------------------------------------------------------------
# Week 4: Budget, POI Verifier, Haversine Transit Fallback
# ---------------------------------------------------------------------------


def test_budget_summary_computes_category_breakdown_and_balance() -> None:
    summary = compute_budget_summary(
        [
            (NodeCategory.STAY, 1200),
            (NodeCategory.FOOD, 450),
            (NodeCategory.SIGHT, 180),
            (NodeCategory.TRANSIT, 120),
        ],
        target_budget=2500,
    )
    assert summary.total_cost == 1950
    assert summary.balance == 550
    assert summary.stay == 1200


@pytest.mark.asyncio
async def test_poi_verifier_domestic_overseas_and_straight_line_transit() -> None:
    verifier = PoiVerifier(maps_provider=FakeMapsProvider())

    domestic = await verifier.lookup_poi(
        session=None, city="大理", query="洱海生态廊道", is_domestic=True
    )
    assert domestic.found is True
    assert domestic.lat is not None

    overseas = await verifier.lookup_poi(
        session=None, city="冲绳", query="万座毛", is_domestic=False
    )
    assert overseas.found is False

    est = estimate_straight_line_transit((25.7024, 100.1846), (25.7100, 100.1900))
    assert est.estimated is True
    assert est.duration_min >= 5


# ---------------------------------------------------------------------------
# Week 4 & 6: Node Micro-Edits, If-Match 409, AI Local Edit Ops & Protection
# ---------------------------------------------------------------------------


def test_apply_ops_protects_user_modified_nodes_and_min_one_invariant() -> None:
    day_id = uuid4()
    locked_id = uuid4()
    free_id = uuid4()
    day = TripDay(id=day_id, trip_id=uuid4(), day_num=1, title="Day 1")
    locked_node = TripNode(
        id=locked_id,
        day_id=day_id,
        position=0,
        start_time=time(10, 30),
        category="sight",
        title="用户手改景点",
        cost=100,
        verified=True,
        user_modified=True,
        alternatives=[],
    )
    free_node = TripNode(
        id=free_id,
        day_id=day_id,
        position=1,
        start_time=time(13, 0),
        category="food",
        title="普通餐厅",
        cost=150,
        verified=True,
        user_modified=False,
        alternatives=[],
    )
    day.nodes = [locked_node, free_node]

    ops = [
        # Attempt to remove locked node without naming it -> MUST be ignored
        AiEditOp(op="remove_node", node_id=str(locked_id)),
        # Remove free node -> allowed
        AiEditOp(op="remove_node", node_id=str(free_id)),
        # Add seaside cafe -> allowed
        AiEditOp(
            op="add_node",
            after=str(locked_id),
            node=NodeDraft(
                time="16:30",
                category=NodeCategory.FOOD,
                title="海景咖啡馆",
                area="海岸",
                desc="看海喝手冲",
                duration_min=60,
                cost=88,
            ),
        ),
    ]
    removed = apply_ops_to_day(day=day, ops=ops, instruction="下午加一家海景咖啡馆")
    assert len(removed) == 1
    assert removed[0].id == free_id
    titles = [n.title for n in sorted(day.nodes, key=lambda x: x.position)]
    assert titles == ["用户手改景点", "海景咖啡馆"]


class _StubTripEditRouterService:
    def __init__(self, trip_id: UUID, node_id: UUID) -> None:
        self._version = 1
        self._trip_id = trip_id
        self._node_id = node_id

    def _detail(self) -> TripDetailResponse:
        return TripDetailResponse(
            id=self._trip_id,
            destination="云南 · 大理",
            days_count=1,
            companions="情侣双人",
            rhythm="松弛慢游",
            budget=3000,
            total_cost=200,
            input_source=InputSource.TEXT,
            status=TripStatus.READY,
            version=self._version,
            created_at=datetime(2026, 12, 16, 12, 0, tzinfo=UTC),
            days=[
                TripDayResponse(
                    id=uuid4(),
                    day_num=1,
                    title="洱海慢游",
                    nodes=[
                        TripNodeResponse(
                            id=self._node_id,
                            position=0,
                            start_time="10:30",
                            category=NodeCategory.SIGHT,
                            title="洱海生态廊道",
                            cost=200,
                            verified=True,
                            user_modified=True,
                        )
                    ],
                )
            ],
        )

    def _check_ver(self, expected_version: int) -> None:
        if expected_version != self._version:
            raise AppError(
                status_code=status.HTTP_409_CONFLICT,
                code=ErrorCode.VERSION_CONFLICT,
                message="版本冲突",
            )

    async def update_node(
        self,
        *,
        user_id: UUID,
        trip_id: UUID,
        node_id: UUID,
        expected_version: int,
        patch: NodePatchRequest,
    ) -> TripDetailResponse:
        _ = (user_id, trip_id, node_id, patch)
        self._check_ver(expected_version)
        self._version += 1
        return self._detail()

    async def create_node(
        self,
        *,
        user_id: UUID,
        trip_id: UUID,
        day_num: int,
        expected_version: int,
        payload: NodeCreateRequest,
    ) -> TripDetailResponse:
        _ = (user_id, trip_id, day_num, payload)
        self._check_ver(expected_version)
        self._version += 1
        return self._detail()

    async def reorder_day_nodes(
        self,
        *,
        user_id: UUID,
        trip_id: UUID,
        day_num: int,
        expected_version: int,
        node_ids: list[UUID],
    ) -> TripDetailResponse:
        _ = (user_id, trip_id, day_num, node_ids)
        self._check_ver(expected_version)
        self._version += 1
        return self._detail()

    async def shuffle_day(
        self, *, user_id: UUID, trip_id: UUID, day_num: int, expected_version: int
    ) -> TripDetailResponse:
        _ = (user_id, trip_id, day_num)
        self._check_ver(expected_version)
        self._version += 1
        return self._detail()

    async def apply_ai_edit(
        self, *, user_id: UUID, trip_id: UUID, day_num: int, instruction: str, expected_version: int
    ) -> AiEditResponse:
        _ = (user_id, trip_id, day_num, instruction)
        self._check_ver(expected_version)
        self._version += 1
        detail = self._detail()
        return AiEditResponse(version=self._version, undo_token=str(uuid4()), day=detail.days[0])

    async def undo_edit(
        self, *, user_id: UUID, trip_id: UUID, expected_version: int, undo_token: str
    ) -> TripDetailResponse:
        _ = (user_id, trip_id, undo_token)
        self._check_ver(expected_version)
        self._version += 1
        return self._detail()


class _AllowQuota:
    async def consume(self, *, user_id: UUID, kind: str) -> int:
        _ = (user_id, kind)
        return 1


@pytest.mark.asyncio
async def test_node_edits_if_match_conflict_and_ai_edit_undo_endpoints() -> None:
    app = create_app()
    user_id = uuid4()
    trip_id = uuid4()
    node_id = uuid4()
    stub = _StubTripEditRouterService(trip_id, node_id)

    app.dependency_overrides[get_current_user_id] = lambda: user_id
    app.dependency_overrides[get_trip_service] = lambda: stub
    app.dependency_overrides[get_edit_service] = lambda: stub
    app.dependency_overrides[get_quota_service] = _AllowQuota

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        # Stale If-Match -> 409 VERSION_CONFLICT
        r_conflict = await client.patch(
            f"/v1/trips/{trip_id}/nodes/{node_id}",
            headers={"If-Match": "99"},
            json={"note": "更新备注"},
        )
        assert r_conflict.status_code == status.HTTP_409_CONFLICT
        assert r_conflict.json()["error"]["code"] == ErrorCode.VERSION_CONFLICT

        # Valid patch -> version 2
        r_patch = await client.patch(
            f"/v1/trips/{trip_id}/nodes/{node_id}",
            headers={"If-Match": "1"},
            json={"note": "更新备注"},
        )
        assert r_patch.status_code == status.HTTP_200_OK
        assert r_patch.json()["version"] == 2

        # AI edit -> version 3 + undo_token
        r_ai = await client.post(
            f"/v1/trips/{trip_id}/ai-edit",
            headers={"If-Match": "2"},
            json={"day_num": 1, "instruction": "下午加一家海景咖啡馆"},
        )
        assert r_ai.status_code == status.HTTP_200_OK
        undo_token = r_ai.json()["undo_token"]
        assert r_ai.json()["version"] == 3

        # Undo -> version 4
        r_undo = await client.post(
            f"/v1/trips/{trip_id}/undo",
            headers={"If-Match": "3"},
            json={"undo_token": undo_token},
        )
        assert r_undo.status_code == status.HTTP_200_OK
        assert r_undo.json()["version"] == 4


# ---------------------------------------------------------------------------
# Week 5: Batch Analytics Events, /v1/me Account Delete, WSS /v1/asr/stream
# ---------------------------------------------------------------------------


@pytest.mark.asyncio
async def test_events_batch_and_delete_me_endpoints() -> None:
    assert _sanitize_props({"days": 4, "raw_input": "secret", "token": "abc"}) == {"days": 4}

    ingested: list[AnalyticsEvent] = []
    deleted_users: list[UUID] = []

    class _FakeEventService:
        async def ingest_batch(self, *, user_id: UUID, events: list[AnalyticsEvent]) -> int:
            _ = user_id
            ingested.extend(events)
            return len(events)

    class _FakeAuthDeleteService:
        async def delete_account(self, *, user_id: UUID) -> None:
            deleted_users.append(user_id)

    app = create_app()
    user_id = uuid4()
    app.dependency_overrides[get_current_user_id] = lambda: user_id
    app.dependency_overrides[get_event_service] = _FakeEventService
    app.dependency_overrides[get_auth_service] = _FakeAuthDeleteService

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        r_ev = await client.post(
            "/v1/events",
            json={"events": [{"name": "trip_reopen", "props": {"days_since": 2}}]},
        )
        assert r_ev.status_code == status.HTTP_202_ACCEPTED
        assert len(ingested) == 1

        r_me = await client.delete("/v1/me")
        assert r_me.status_code == status.HTTP_204_NO_CONTENT
        assert deleted_users == [user_id]


def test_asr_websocket_stream_matches_realtime_schema() -> None:
    settings = Settings(jwt_secret="ws-unit-test-secret-32-bytes-long!!")
    user_id = uuid4()
    token, _ = create_access_token(user_id, settings)

    app = create_app(settings)
    app.dependency_overrides[get_settings] = lambda: settings
    app.dependency_overrides[get_asr_service] = lambda: AsrService(
        asr_provider=FakeAsrProvider(),
        quota_service=_AllowQuota(),  # type: ignore[arg-type]  # lightweight unit double
    )

    schema_defs = json.loads(REALTIME_SCHEMA_PATH.read_text(encoding="utf-8"))["$defs"]
    client = TestClient(app)

    # Unauthorized WS -> error frame matching asrServerError
    with client.websocket_connect("/v1/asr/stream") as ws_unauth:
        err_frame = ws_unauth.receive_json()
        jsonschema.validate(instance=err_frame, schema=schema_defs["asrServerError"])
        assert err_frame["code"] == "UNAUTHORIZED"

    # Authorized WS -> start -> PCM bytes -> stop -> partial & final frames
    with client.websocket_connect(f"/v1/asr/stream?token={token}") as ws:
        ws.send_json({"type": "start", "sample_rate": 16000, "format": "pcm_s16le"})
        ws.send_bytes(b"\x00\x01" * 1600)
        ws.send_json({"type": "stop"})

        partial_frame = ws.receive_json()
        final_frame = ws.receive_json()
        jsonschema.validate(instance=partial_frame, schema=schema_defs["asrServerPartial"])
        jsonschema.validate(instance=final_frame, schema=schema_defs["asrServerFinal"])
        assert "大理" in final_frame["text"]
