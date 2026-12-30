"""Tests for Week 7 (Fallback LLM, AMap provider) & Week 8 (security headers, rate limit)."""

from __future__ import annotations

import httpx
import pytest
from fastapi import status

from app.main import create_app
from app.providers.llm.base import LlmResponse
from app.providers.llm.fake import FakeLlmProvider
from app.providers.llm.resilient import FallbackLlmProvider
from app.providers.maps.amap import AmapMapsProvider


class _FailingPrimaryLlm:
    async def complete_json(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        model: str,
        timeout_seconds: float = 30.0,
    ) -> LlmResponse:
        _ = (system_prompt, user_prompt, model, timeout_seconds)
        raise httpx.ReadTimeout("simulated primary timeout")


@pytest.mark.asyncio
async def test_fallback_llm_provider_switches_to_backup_on_primary_failure() -> None:
    provider = FallbackLlmProvider(
        primary=_FailingPrimaryLlm(),
        fallback=FakeLlmProvider(),
        fallback_model="deepseek-chat",
    )
    resp = await provider.complete_json(
        system_prompt="sys",
        user_prompt="usr",
        model="qwen-plus",
    )
    assert resp.provider == "fake"
    assert resp.model == "deepseek-chat"


@pytest.mark.asyncio
async def test_amap_maps_provider_parses_poi_and_walking_transit() -> None:
    def _mock_handler(request: httpx.Request) -> httpx.Response:
        if request.url.path.endswith("/place/text"):
            return httpx.Response(
                200,
                json={
                    "status": "1",
                    "pois": [
                        {
                            "id": "B000A83C61",
                            "name": "洱海生态廊道",
                            "address": "云南省大理白族自治州大理市",
                            "location": "100.184621,25.702412",
                            "citycode": "0872",
                        }
                    ],
                },
            )
        if request.url.path.endswith("/direction/walking"):
            return httpx.Response(
                200,
                json={"status": "1", "route": {"paths": [{"distance": "950", "duration": "720"}]}},
            )
        return httpx.Response(404)

    async with httpx.AsyncClient(transport=httpx.MockTransport(_mock_handler)) as client:
        amap = AmapMapsProvider(api_key="test-key", http_client=client)
        poi = await amap.search_poi(city="大理", query="洱海生态廊道")
        assert poi.found is True
        assert poi.poi_id == "B000A83C61"
        assert poi.lat == pytest.approx(25.702412)
        assert poi.lng == pytest.approx(100.184621)

        transit = await amap.estimate_transit(
            origin=(25.7024, 100.1846),
            destination=(25.7090, 100.1900),
        )
        assert transit.summary == "步行 12 分钟"
        assert transit.estimated is False


@pytest.mark.asyncio
async def test_security_headers_attached_to_responses() -> None:
    app = create_app()
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        resp = await client.get("/v1/healthz")

    assert resp.status_code == status.HTTP_200_OK
    assert resp.headers["X-Content-Type-Options"] == "nosniff"
    assert resp.headers["X-Frame-Options"] == "DENY"
    assert resp.headers["Referrer-Policy"] == "no-referrer"
