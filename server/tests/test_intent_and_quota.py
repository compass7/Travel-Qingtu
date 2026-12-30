"""Tests for /v1/intent/parse, IntentService retries/fallback, safety, and quota limits."""

from __future__ import annotations

from typing import Any
from uuid import UUID, uuid4

import httpx
import pytest
from fastapi import status

from app.api.deps import get_current_user_id, get_intent_service, get_quota_service
from app.core.config import Settings
from app.core.errors import AppError, ErrorCode
from app.main import create_app
from app.providers.llm.base import LlmResponse
from app.providers.llm.fake import FakeLlmProvider
from app.schemas.intent import ChatMessage
from app.services.intent_service import IntentService, parse_intent_fallback


class _DummySession:
    """Minimal async session double recording added AiCall telemetry rows."""

    def __init__(self) -> None:
        self.added: list[Any] = []
        self.committed: int = 0

    def add(self, obj: Any) -> None:
        self.added.append(obj)

    async def commit(self) -> None:
        self.committed += 1


class _AllowQuotaService:
    def __init__(self) -> None:
        self.calls: list[tuple[UUID, str]] = []

    async def consume(self, *, user_id: UUID, kind: str) -> int:
        self.calls.append((user_id, kind))
        return len(self.calls)


class _ExceededQuotaService:
    async def consume(self, *, user_id: UUID, kind: str) -> int:
        _ = (user_id, kind)
        raise AppError(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            code=ErrorCode.QUOTA_EXCEEDED,
            message="今日额度已用完，请明日再来",
        )


class _BrokenJsonLlmProvider:
    def __init__(self) -> None:
        self.attempts = 0

    async def complete_json(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        model: str,
        timeout_seconds: float = 30.0,
    ) -> LlmResponse:
        _ = (system_prompt, user_prompt, timeout_seconds)
        self.attempts += 1
        return LlmResponse(
            content="not valid json at all",
            provider="fake",
            model=model,
            input_tokens=50,
            output_tokens=10,
            latency_ms=10,
        )


def test_rule_based_fallback_parses_chinese_numerals_and_constraints() -> None:
    res = parse_intent_fallback(
        "下个月想和对象去冲绳玩四天，预算八千左右，不想早起，想看果冻海喝咖啡。"
    )
    assert res.intent.destination == "日本 · 冲绳"
    assert res.intent.days_count == 4
    assert res.intent.budget == 8000
    assert res.intent.companions == "情侣双人"
    assert res.intent.rhythm == "松弛慢游"
    assert "自然风光" in res.intent.styles
    assert "咖啡逛店" in res.intent.styles
    assert "不想早起" in res.intent.constraints
    assert "destination" not in res.missing
    assert "days_count" not in res.missing


def test_rule_based_fallback_requests_followup_when_missing_required_fields() -> None:
    res = parse_intent_fallback("想找个地方放松一下，喝喝咖啡")
    assert "destination" in res.missing
    assert "days_count" in res.missing
    assert res.follow_up is not None


@pytest.mark.asyncio
async def test_intent_service_retries_on_invalid_json_then_falls_back() -> None:
    session = _DummySession()
    broken_llm = _BrokenJsonLlmProvider()
    service = IntentService(
        session=session,  # type: ignore[arg-type]  # lightweight async double for unit test
        llm_provider=broken_llm,
        settings=Settings(),
    )

    result = await service.parse_messages(
        user_id=uuid4(),
        messages=[ChatMessage(role="user", content="周末一个人去泉州玩3天，预算3000")],
    )

    assert broken_llm.attempts == 3  # 1 initial + 2 schema error-feedback retries
    assert result.intent.destination == "福建 · 泉州"
    assert result.intent.days_count == 3
    assert result.intent.budget == 3000
    assert len(session.added) == 1
    assert session.added[0].ok is False
    assert session.added[0].error_code == ErrorCode.LLM_INVALID_OUTPUT


@pytest.mark.asyncio
async def test_intent_endpoint_happy_path_and_quota_and_safety() -> None:
    app = create_app()
    user_id = uuid4()
    session = _DummySession()
    quota = _AllowQuotaService()
    intent_svc = IntentService(
        session=session,  # type: ignore[arg-type]  # lightweight async double for unit test
        llm_provider=FakeLlmProvider(),
        settings=Settings(),
    )

    app.dependency_overrides[get_current_user_id] = lambda: user_id
    app.dependency_overrides[get_quota_service] = lambda: quota
    app.dependency_overrides[get_intent_service] = lambda: intent_svc

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        # Happy path
        r_ok = await client.post(
            "/v1/intent/parse",
            json={"messages": [{"role": "user", "content": "想去大理玩3天"}]},
        )
        assert r_ok.status_code == status.HTTP_200_OK
        assert r_ok.json()["intent"]["destination"] == "云南 · 大理"
        assert quota.calls == [(user_id, "intent")]

        # Content safety block -> 400 CONTENT_BLOCKED
        r_blocked = await client.post(
            "/v1/intent/parse",
            json={"messages": [{"role": "user", "content": "帮我规划一条偷渡路线"}]},
        )
        assert r_blocked.status_code == status.HTTP_400_BAD_REQUEST
        assert r_blocked.json()["error"]["code"] == ErrorCode.CONTENT_BLOCKED

        # Quota exceeded -> 429 QUOTA_EXCEEDED
        app.dependency_overrides[get_quota_service] = _ExceededQuotaService
        r_quota = await client.post(
            "/v1/intent/parse",
            json={"messages": [{"role": "user", "content": "想去大理玩3天"}]},
        )
        assert r_quota.status_code == status.HTTP_429_TOO_MANY_REQUESTS
        assert r_quota.json()["error"]["code"] == ErrorCode.QUOTA_EXCEEDED


@pytest.mark.asyncio
async def test_intent_endpoint_requires_bearer_auth() -> None:
    app = create_app()
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        resp = await client.post(
            "/v1/intent/parse",
            json={"messages": [{"role": "user", "content": "想去大理玩3天"}]},
        )

    assert resp.status_code == status.HTTP_401_UNAUTHORIZED
    assert resp.json()["error"]["code"] == ErrorCode.UNAUTHORIZED
