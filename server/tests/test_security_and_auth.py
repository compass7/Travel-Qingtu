"""Unit tests for JWT security helpers and /v1/auth endpoints."""

from __future__ import annotations

from uuid import UUID, uuid4

import httpx
import pytest
from fastapi import status

from app.api.deps import get_auth_service
from app.core.config import Settings
from app.core.errors import AppError, ErrorCode
from app.core.security import (
    create_access_token,
    decode_access_token,
    generate_refresh_token,
    hash_token,
)
from app.main import create_app
from app.schemas.auth import TokenPairResponse


def test_jwt_access_token_roundtrip_and_tamper_rejection() -> None:
    settings = Settings(jwt_secret="unit-test-secret-32-bytes-minimum!!")
    user_id = uuid4()

    token, ttl = create_access_token(user_id, settings)
    assert ttl == settings.jwt_access_ttl_seconds
    assert decode_access_token(token, settings) == user_id

    wrong_settings = Settings(jwt_secret="different-secret-32-bytes-minimum!!")
    with pytest.raises(AppError) as exc_info:
        decode_access_token(token, wrong_settings)
    assert exc_info.value.status_code == status.HTTP_401_UNAUTHORIZED
    assert exc_info.value.code == ErrorCode.UNAUTHORIZED


def test_refresh_token_hashing_is_deterministic_and_unique() -> None:
    t1 = generate_refresh_token()
    t2 = generate_refresh_token()
    assert t1 != t2
    assert hash_token(t1) == hash_token(t1)
    assert hash_token(t1) != t1
    assert len(hash_token(t1)) == 64


class _InMemoryAuthService:
    def __init__(self) -> None:
        self._devices: dict[str, UUID] = {}
        self._tokens: dict[str, UUID] = {}
        self._settings = Settings(jwt_secret="unit-test-secret-32-bytes-minimum!!")

    async def authenticate_device(self, *, device_id: str) -> TokenPairResponse:
        user_id = self._devices.setdefault(device_id, uuid4())
        return self._issue(user_id)

    async def rotate_refresh_token(self, *, raw_refresh_token: str) -> TokenPairResponse:
        token_hash = hash_token(raw_refresh_token)
        user_id = self._tokens.pop(token_hash, None)
        if user_id is None:
            raise AppError(
                status_code=status.HTTP_401_UNAUTHORIZED,
                code=ErrorCode.UNAUTHORIZED,
                message="刷新令牌无效，请重新登录",
            )
        return self._issue(user_id)

    def _issue(self, user_id: UUID) -> TokenPairResponse:
        access, ttl = create_access_token(user_id, self._settings)
        refresh = generate_refresh_token()
        self._tokens[hash_token(refresh)] = user_id
        return TokenPairResponse(
            access_token=access,
            refresh_token=refresh,
            expires_in=ttl,
            user_id=user_id,
        )


@pytest.mark.asyncio
async def test_device_auth_and_refresh_rotation_flow() -> None:
    app = create_app()
    fake_auth = _InMemoryAuthService()
    app.dependency_overrides[get_auth_service] = lambda: fake_auth

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        r1 = await client.post("/v1/auth/device", json={"device_id": "ios-device-0001"})
        assert r1.status_code == status.HTTP_200_OK
        pair1 = r1.json()
        assert pair1["expires_in"] == 900

        # Refresh rotates token
        r2 = await client.post("/v1/auth/refresh", json={"refresh_token": pair1["refresh_token"]})
        assert r2.status_code == status.HTTP_200_OK
        pair2 = r2.json()
        assert pair2["user_id"] == pair1["user_id"]
        assert pair2["refresh_token"] != pair1["refresh_token"]

        # Reusing rotated token fails with 401 UNAUTHORIZED
        r3 = await client.post("/v1/auth/refresh", json={"refresh_token": pair1["refresh_token"]})
        assert r3.status_code == status.HTTP_401_UNAUTHORIZED
        assert r3.json()["error"]["code"] == ErrorCode.UNAUTHORIZED
