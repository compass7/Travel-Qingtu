"""Authentication and health check DTOs matching contracts/openapi.json."""

from __future__ import annotations

from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class DeviceAuthRequest(BaseModel):
    """Register or login with anonymous device identifier."""

    model_config = ConfigDict(extra="forbid")

    device_id: str = Field(min_length=8, max_length=128)


class RefreshTokenRequest(BaseModel):
    """Rotate refresh token to obtain a new token pair."""

    model_config = ConfigDict(extra="forbid")

    refresh_token: str = Field(min_length=16, max_length=512)


class SmsSendRequest(BaseModel):
    """Request a 6-digit SMS login code for a mainland China mobile number."""

    model_config = ConfigDict(extra="forbid")

    phone: str = Field(
        pattern=r"^1[3-9]\d{9}$",
        description="11 位中国大陆手机号",
    )


class SmsSendResponse(BaseModel):
    """Confirmation payload after requesting an SMS verification code."""

    model_config = ConfigDict(extra="forbid")

    sent: bool = True
    cooldown_seconds: int = Field(default=60, ge=1)


class PhoneAuthRequest(BaseModel):
    """Login or auto-register via phone number and 6-digit verification code."""

    model_config = ConfigDict(extra="forbid")

    phone: str = Field(
        pattern=r"^1[3-9]\d{9}$",
        description="11 位中国大陆手机号",
    )
    code: str = Field(
        pattern=r"^\d{6}$",
        description="6 位数字验证码（当前阶段任意 6 位数字即可）",
    )
    device_id: str | None = Field(default=None, min_length=8, max_length=128)
    consent_version: str | None = Field(default="2026-12", max_length=32)


class LogoutRequest(BaseModel):
    """Optional refresh token to revoke during logout."""

    model_config = ConfigDict(extra="forbid")

    refresh_token: str | None = Field(default=None, min_length=16, max_length=512)


class UserProfileBrief(BaseModel):
    """Compact authenticated user identity returned alongside issued tokens."""

    model_config = ConfigDict(extra="forbid")

    id: UUID
    auth_type: Literal["guest", "phone"]
    masked_phone: str | None = None
    nickname: str
    avatar_preset: str


class TokenPairResponse(BaseModel):
    """Issued JWT access token and rotatable refresh token."""

    model_config = ConfigDict(extra="forbid")

    access_token: str
    refresh_token: str
    expires_in: int = Field(ge=1)
    user_id: UUID


class PhoneAuthResponse(TokenPairResponse):
    """Phone login response extending TokenPairResponse with user identity & merge info."""

    is_new_user: bool = False
    merged_trips_count: int = Field(default=0, ge=0)
    user: UserProfileBrief


class HealthResponse(BaseModel):
    """Liveness / readiness probe payload."""

    model_config = ConfigDict(extra="forbid")

    status: Literal["ok"] = "ok"
