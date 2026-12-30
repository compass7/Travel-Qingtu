"""JWT access token issuance/verification and refresh token hashing."""

from __future__ import annotations

import hashlib
import secrets
from datetime import UTC, datetime, timedelta
from uuid import UUID

import jwt
from fastapi import status

from app.core.config import Settings
from app.core.errors import AppError, ErrorCode


def hash_token(raw_token: str) -> str:
    """Hash a refresh token with SHA-256 for database storage."""
    return hashlib.sha256(raw_token.encode("utf-8")).hexdigest()


def generate_refresh_token() -> str:
    """Generate a cryptographically secure URL-safe refresh token."""
    return secrets.token_urlsafe(48)


def create_access_token(user_id: UUID, settings: Settings) -> tuple[str, int]:
    """Sign a short-lived JWT access token and return (token, ttl_seconds)."""
    now = datetime.now(tz=UTC)
    exp = now + timedelta(seconds=settings.jwt_access_ttl_seconds)
    payload = {
        "sub": str(user_id),
        "type": "access",
        "iat": int(now.timestamp()),
        "exp": int(exp.timestamp()),
    }
    encoded = jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)
    return encoded, settings.jwt_access_ttl_seconds


def decode_access_token(token: str, settings: Settings) -> UUID:
    """Verify JWT access token and return authenticated user UUID."""
    try:
        payload = jwt.decode(
            token,
            settings.jwt_secret,
            algorithms=[settings.jwt_algorithm],
            options={"require": ["sub", "exp", "type"]},
        )
    except jwt.PyJWTError as exc:
        raise AppError(
            status_code=status.HTTP_401_UNAUTHORIZED,
            code=ErrorCode.UNAUTHORIZED,
            message="登录状态已失效，请重新认证",
        ) from exc

    if payload.get("type") != "access":
        raise AppError(
            status_code=status.HTTP_401_UNAUTHORIZED,
            code=ErrorCode.UNAUTHORIZED,
            message="无效的访问令牌类型",
        )

    sub = payload.get("sub")
    if not isinstance(sub, str):
        raise AppError(
            status_code=status.HTTP_401_UNAUTHORIZED,
            code=ErrorCode.UNAUTHORIZED,
            message="令牌缺少用户标识",
        )

    try:
        return UUID(sub)
    except ValueError as exc:
        raise AppError(
            status_code=status.HTTP_401_UNAUTHORIZED,
            code=ErrorCode.UNAUTHORIZED,
            message="令牌用户标识格式错误",
        ) from exc
