"""Tests for Week 3 generation pipeline, idempotency, job cancel, and SSE Last-Event-ID."""

from __future__ import annotations

import asyncio
import json
from collections.abc import AsyncIterator
from pathlib import Path
from uuid import UUID, uuid4

import httpx
import jsonschema
import pytest
from fastapi import status

from app.api.deps import get_current_user_id, get_job_service
from app.core.config import Settings
from app.core.errors import ErrorCode
from app.domain.models import InputSource, JobStage, JobStatus
from app.main import create_app
from app.providers.llm.fake import FakeLlmProvider
from app.schemas.jobs import GenerationJobResponse, TripGenerateRequest, TripGenerateResponse
from app.services.generation.pipeline import (
    GenerationPipeline,
    _extract_amap_city,
    _strip_parenthetical_note,
)
from app.services.job_service import format_sse_frame

REPO_ROOT = Path(__file__).resolve().parents[2]
REALTIME_SCHEMA_PATH = REPO_ROOT / "contracts" / "realtime-events.schema.json"


class _InMemoryJobService:
    """In-memory JobService double covering idempotency, cancel, and SSE replay."""

    def __init__(self) -> None:
        self._idem: dict[tuple[UUID, str], TripGenerateResponse] = {}
        self._jobs: dict[UUID, GenerationJobResponse] = {}
        self._events: dict[UUID, list[tuple[int, str, dict[str, object]]]] = {}

    async def submit_generation(
        self,
        *,
        user_id: UUID,
        idempotency_key: str,
        req: TripGenerateRequest,
    ) -> TripGenerateResponse:
        key = (user_id, idempotency_key)
        if key in self._idem:
            return self._idem[key]

        job_id = uuid4()
        trip_id = uuid4()
        resp = TripGenerateResponse(job_id=job_id, trip_id=trip_id)
        self._idem[key] = resp
        self._jobs[job_id] = GenerationJobResponse(
            id=job_id,
            trip_id=trip_id,
            status=JobStatus.RUNNING,
            stage=JobStage.OUTLINE,
            completed_days=[1],
        )
        self._events[job_id] = [
            (1, "stage", {"stage": "outline", "message": "正在规划整体动线"}),
            (2, "day_ready", {"day_num": 1, "title": "第 1 天 · 海岸慢时光", "node_count": 3}),
            (3, "stage", {"stage": "budget", "message": "正在汇总预算"}),
            (4, "done", {"trip_id": str(trip_id), "total_cost": req.budget - 500}),
        ]
        return resp

    async def get_job(self, *, user_id: UUID, job_id: UUID) -> GenerationJobResponse:
        _ = user_id
        return self._jobs[job_id]

    async def cancel_job(self, *, user_id: UUID, job_id: UUID) -> GenerationJobResponse:
        _ = user_id
        current = self._jobs[job_id]
        updated = GenerationJobResponse(
            id=current.id,
            trip_id=current.trip_id,
            status=JobStatus.CANCELED,
            stage=current.stage,
            completed_days=current.completed_days,
        )
        self._jobs[job_id] = updated
        return updated

    async def stream_events(
        self,
        *,
        user_id: UUID,
        job_id: UUID,
        last_event_id: int = 0,
    ) -> AsyncIterator[str]:
        _ = user_id
        for ev_id, ev_type, payload in self._events[job_id]:
            if ev_id > last_event_id:
                yield format_sse_frame(event_id=ev_id, event_type=ev_type, payload=payload)


@pytest.mark.asyncio
async def test_pipeline_outline_and_parallel_days_with_fake_llm() -> None:
    pipeline = GenerationPipeline(
        session_factory=None,  # type: ignore[arg-type]  # direct LLM stage unit test
        llm_provider=FakeLlmProvider(),
        settings=Settings(),
    )
    req_summary = "目的地：云南 · 大理\n天数：4\n预算：5000 元"
    outline, _, retries = await pipeline.generate_outline(req_summary)
    assert retries == 0
    assert len(outline.days) == 4

    semaphore = asyncio.Semaphore(5)
    results = await asyncio.gather(
        *[
            pipeline.generate_single_day(
                request_summary=req_summary,
                day_outline=day_outline,
                semaphore=semaphore,
            )
            for day_outline in outline.days
        ]
    )
    assert len(results) == 4
    assert [draft.day_num for draft, _, _ in results] == [1, 2, 3, 4]
    assert all(len(draft.nodes) == 3 for draft, _, _ in results)


@pytest.mark.asyncio
async def test_generate_idempotency_and_sse_contract_validation_and_replay() -> None:
    app = create_app()
    user_id = uuid4()
    fake_jobs = _InMemoryJobService()
    app.dependency_overrides[get_current_user_id] = lambda: user_id
    app.dependency_overrides[get_job_service] = lambda: fake_jobs

    payload = {
        "destination": "云南 · 大理",
        "days_count": 3,
        "companions": "情侣双人",
        "rhythm": "松弛慢游",
        "budget": 4500,
        "styles": ["自然风光", "咖啡逛店"],
        "constraints": ["不想早起"],
        "input_source": InputSource.TEXT.value,
        "raw_input": "想去大理玩 3 天",
    }

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        # Missing Idempotency-Key -> 422 VALIDATION_ERROR
        r_no_key = await client.post("/v1/trips/generate", json=payload)
        assert r_no_key.status_code == status.HTTP_422_UNPROCESSABLE_ENTITY
        assert r_no_key.json()["error"]["code"] == ErrorCode.VALIDATION_ERROR

        # First submission -> 202 Accepted
        r1 = await client.post(
            "/v1/trips/generate",
            headers={"Idempotency-Key": "idem-key-00001"},
            json=payload,
        )
        assert r1.status_code == status.HTTP_202_ACCEPTED
        job_id = r1.json()["job_id"]

        # Duplicate submission returns identical job_id & trip_id
        r2 = await client.post(
            "/v1/trips/generate",
            headers={"Idempotency-Key": "idem-key-00001"},
            json=payload,
        )
        assert r2.status_code == status.HTTP_202_ACCEPTED
        assert r2.json() == r1.json()

        # Poll job status
        r_status = await client.get(f"/v1/jobs/{job_id}")
        assert r_status.status_code == status.HTTP_200_OK
        assert r_status.json()["completed_days"] == [1]

        # Stream full SSE events and validate every frame against realtime-events.schema.json
        r_sse = await client.get(f"/v1/jobs/{job_id}/events")
        assert r_sse.status_code == status.HTTP_200_OK
        assert r_sse.headers["content-type"].startswith("text/event-stream")

        schema_defs = json.loads(REALTIME_SCHEMA_PATH.read_text(encoding="utf-8"))["$defs"]
        schema_map = {
            "stage": schema_defs["sseStageEvent"],
            "day_ready": schema_defs["sseDayReadyEvent"],
            "done": schema_defs["sseDoneEvent"],
            "error": schema_defs["sseErrorEvent"],
        }
        blocks = [b for b in r_sse.text.strip().split("\n\n") if b]
        assert len(blocks) == 4
        for block in blocks:
            lines = dict(line.split(": ", 1) for line in block.split("\n"))
            jsonschema.validate(
                instance=json.loads(lines["data"]), schema=schema_map[lines["event"]]
            )

        # Reconnect with Last-Event-ID: 2 -> only events 3 and 4 replayed
        r_replay = await client.get(
            f"/v1/jobs/{job_id}/events",
            headers={"Last-Event-ID": "2"},
        )
        replay_blocks = [b for b in r_replay.text.strip().split("\n\n") if b]
        assert len(replay_blocks) == 2
        assert replay_blocks[0].startswith("id: 3\n")
        assert replay_blocks[1].startswith("id: 4\n")

        # Cancel job
        r_cancel = await client.post(f"/v1/jobs/{job_id}/cancel")
        assert r_cancel.status_code == status.HTTP_200_OK
        assert r_cancel.json()["status"] == JobStatus.CANCELED.value


def test_amap_city_and_parenthetical_helpers() -> None:
    assert _extract_amap_city("四川 · 成都") == "成都"
    assert _extract_amap_city("云南 / 大理") == "大理"
    assert _extract_amap_city("杭州") == "杭州"
    assert _strip_parenthetical_note("钟水饺（人民公园店）") == "钟水饺"
    assert _strip_parenthetical_note("青羊宫(西门)") == "青羊宫"
    assert _strip_parenthetical_note("鹤鸣茶社") == "鹤鸣茶社"
