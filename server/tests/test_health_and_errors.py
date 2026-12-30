"""Tests for /v1/healthz, /v1/readyz, middleware, and unified error envelopes."""

from __future__ import annotations

import httpx
import pytest
from fastapi import status

from app.api.deps import get_auth_service, get_health_service
from app.core.errors import AppError, ErrorCode
from app.main import create_app


class _HealthyService:
    async def ensure_ready(self) -> None:
        return None


class _UnhealthyService:
    async def ensure_ready(self) -> None:
        raise AppError(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            code=ErrorCode.INTERNAL_ERROR,
            message="数据库连接暂不可用",
        )


@pytest.mark.asyncio
async def test_healthz_ok_and_request_id() -> None:
    app = create_app()
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        resp = await client.get("/v1/healthz", headers={"X-Request-ID": "req-test-123"})

    assert resp.status_code == status.HTTP_200_OK
    assert resp.json() == {"status": "ok"}
    assert resp.headers["X-Request-ID"] == "req-test-123"


@pytest.mark.asyncio
async def test_readyz_healthy() -> None:
    app = create_app()
    app.dependency_overrides[get_health_service] = _HealthyService
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        resp = await client.get("/v1/readyz")

    assert resp.status_code == status.HTTP_200_OK
    assert resp.json() == {"status": "ok"}


@pytest.mark.asyncio
async def test_readyz_unhealthy_returns_unified_error_envelope() -> None:
    app = create_app()
    app.dependency_overrides[get_health_service] = _UnhealthyService
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        resp = await client.get("/v1/readyz")

    assert resp.status_code == status.HTTP_503_SERVICE_UNAVAILABLE
    body = resp.json()
    assert body["error"]["code"] == ErrorCode.INTERNAL_ERROR
    assert "数据库" in body["error"]["message"]


@pytest.mark.asyncio
async def test_validation_error_uses_unified_error_envelope() -> None:
    app = create_app()
    app.dependency_overrides[get_auth_service] = object
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        resp = await client.post("/v1/auth/device", json={"device_id": "short"})

    assert resp.status_code == status.HTTP_422_UNPROCESSABLE_ENTITY
    body = resp.json()
    assert body["error"]["code"] == ErrorCode.VALIDATION_ERROR
    assert isinstance(body["error"]["message"], str)
