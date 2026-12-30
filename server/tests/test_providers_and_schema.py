"""Tests for fake providers, 12-table ORM metadata, and realtime schema contracts."""

from __future__ import annotations

import json
from collections.abc import AsyncIterator
from pathlib import Path
from uuid import uuid4

import jsonschema
import pytest

from app.db.models import Base
from app.providers.asr.fake import FakeAsrProvider
from app.providers.llm.fake import FakeLlmProvider
from app.providers.maps.fake import FakeMapsProvider

REPO_ROOT = Path(__file__).resolve().parents[2]
REALTIME_SCHEMA_PATH = REPO_ROOT / "contracts" / "realtime-events.schema.json"


def test_orm_metadata_has_15_tables_and_all_chinese_comments() -> None:
    expected_tables = {
        "users",
        "refresh_tokens",
        "user_preferences",
        "user_inspirations",
        "trips",
        "trip_days",
        "trip_nodes",
        "trip_edit_snapshots",
        "generation_jobs",
        "generation_job_events",
        "ai_calls",
        "poi_cache",
        "destination_media_cache",
        "usage_counters",
        "events",
    }
    assert set(Base.metadata.tables.keys()) == expected_tables

    total_columns = 0
    for table in Base.metadata.tables.values():
        assert table.comment, f"Table {table.name} missing Chinese comment"
        for col in table.columns:
            total_columns += 1
            assert col.comment, f"Column {table.name}.{col.name} missing Chinese comment"
    assert total_columns == 159


@pytest.mark.asyncio
async def test_fake_providers_are_deterministic_and_offline() -> None:
    llm = FakeLlmProvider()
    resp = await llm.complete_json(system_prompt="sys", user_prompt="usr", model="qwen-turbo")
    parsed = json.loads(resp.content)
    assert resp.provider == "fake"
    assert parsed["intent"]["destination"] == "云南 · 大理"

    maps = FakeMapsProvider()
    poi = await maps.search_poi(city="大理", query="洱海生态廊道")
    assert poi.found is True
    assert poi.lat is not None and poi.lng is not None
    transit = await maps.estimate_transit(origin=(25.7, 100.1), destination=(25.72, 100.12))
    assert transit.duration_min > 0

    async def _chunks() -> AsyncIterator[bytes]:
        yield b"\x00\x01" * 1600
        yield b"\x00\x02" * 1600

    asr = FakeAsrProvider()
    events = [ev async for ev in asr.stream_transcribe(_chunks())]
    assert [ev.kind for ev in events] == ["partial", "final"]


def test_realtime_events_match_shared_json_schema() -> None:
    schema = json.loads(REALTIME_SCHEMA_PATH.read_text(encoding="utf-8"))
    defs = schema["$defs"]

    jsonschema.validate(
        instance={"stage": "outline", "message": "正在规划整体动线"},
        schema=defs["sseStageEvent"],
    )
    jsonschema.validate(
        instance={"day_num": 1, "title": "抵达与洱海日落", "node_count": 3},
        schema=defs["sseDayReadyEvent"],
    )
    jsonschema.validate(
        instance={"trip_id": str(uuid4()), "total_cost": 4200},
        schema=defs["sseDoneEvent"],
    )
    jsonschema.validate(
        instance={"type": "final", "text": "下个月想去大理玩三天"},
        schema=defs["asrServerFinal"],
    )
