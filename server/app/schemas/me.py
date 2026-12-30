"""User profile, preferences, quota summary, and saved inspiration DTOs (/v1/me)."""

from __future__ import annotations

from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, model_validator

AvatarPreset = Literal["bird", "ocean", "mint", "sunset", "lavender", "glacier"]
RhythmChoice = Literal["松弛慢游", "张弛有度", "高效打卡"]
BudgetTierChoice = Literal["轻巧经济", "舒适品质", "精致轻奢", "奢享定制"]
QuotaKindWire = Literal["generate", "ai_edit", "asr", "intent"]


class UserProfileResponse(BaseModel):
    """Authenticated user's profile identity (phone always masked)."""

    model_config = ConfigDict(extra="forbid")

    id: UUID
    auth_type: Literal["guest", "phone"]
    masked_phone: str | None = None
    nickname: str
    avatar_preset: AvatarPreset
    consent_version: str | None = None
    created_at: datetime


class UserProfilePatchRequest(BaseModel):
    """Partial update payload for nickname and/or avatar theme preset."""

    model_config = ConfigDict(extra="forbid")

    nickname: str | None = Field(default=None, min_length=1, max_length=16)
    avatar_preset: AvatarPreset | None = None

    @model_validator(mode="after")
    def validate_non_empty_patch(self) -> UserProfilePatchRequest:
        if self.nickname is not None:
            self.nickname = self.nickname.strip()
            if not self.nickname:
                msg = "昵称不能为空"
                raise ValueError(msg)
        if self.nickname is None and self.avatar_preset is None:
            msg = "至少需要提供一项要修改的资料"
            raise ValueError(msg)
        return self


class UserPreferencesPayload(BaseModel):
    """Persistent default travel preferences carried into new itineraries."""

    model_config = ConfigDict(extra="forbid")

    default_rhythm: RhythmChoice = "松弛慢游"
    default_habits: list[str] = Field(
        default_factory=lambda: ["不早起（10点后出发）", "顺路少折返", "避开网红排队"],
        max_length=20,
    )
    custom_habits: list[str] = Field(default_factory=list, max_length=12)
    home_city: str = Field(default="上海", min_length=1, max_length=32)
    budget_tier: BudgetTierChoice = "舒适品质"


class UserStatsResponse(BaseModel):
    """Aggregated travel statistics shown in the Profile Hero Card."""

    model_config = ConfigDict(extra="forbid")

    trips_count: int = Field(ge=0)
    inspirations_count: int = Field(ge=0)
    total_planned_days: int = Field(ge=0)


class MeResponse(BaseModel):
    """Aggregated /v1/me payload for the Profile Center."""

    model_config = ConfigDict(extra="forbid")

    profile: UserProfileResponse
    stats: UserStatsResponse
    preferences: UserPreferencesPayload


class QuotaItemResponse(BaseModel):
    """Daily usage and remaining count for a single AI capability."""

    model_config = ConfigDict(extra="forbid")

    kind: QuotaKindWire
    label: str
    used: int = Field(ge=0)
    limit: int = Field(ge=1)
    remaining: int = Field(ge=0)


class QuotaSummaryResponse(BaseModel):
    """Real-time daily AI quota breakdown for the current Asia/Shanghai business day."""

    model_config = ConfigDict(extra="forbid")

    day: date
    reset_at: datetime
    items: list[QuotaItemResponse]


class InspirationCreateRequest(BaseModel):
    """Payload to bookmark a travel route inspiration (from Trip Detail or presets)."""

    model_config = ConfigDict(extra="forbid")

    template_key: str | None = Field(default=None, max_length=80)
    destination: str = Field(min_length=1, max_length=80)
    days_count: int = Field(ge=1, le=10)
    budget: int = Field(default=0, ge=0)
    companions: str = Field(default="情侣双人", min_length=1, max_length=32)
    rhythm: str = Field(default="松弛慢游", min_length=1, max_length=32)
    art_key: str = Field(default="custom", min_length=1, max_length=32)
    tagline: str = Field(default="", max_length=200)
    styles: list[str] = Field(default_factory=list, max_length=10)
    cover_image_url: str | None = Field(default=None, max_length=512)
    thumb_image_url: str | None = Field(default=None, max_length=512)


class InspirationResponse(BaseModel):
    """Single saved travel inspiration route."""

    model_config = ConfigDict(extra="forbid")

    id: UUID
    template_key: str | None = None
    destination: str
    days_count: int = Field(ge=1, le=10)
    budget: int = Field(ge=0)
    companions: str
    rhythm: str
    art_key: str
    tagline: str
    styles: list[str]
    cover_image_url: str | None = None
    thumb_image_url: str | None = None
    created_at: datetime


class InspirationListResponse(BaseModel):
    """List wrapper for user's saved travel inspirations."""

    model_config = ConfigDict(extra="forbid")

    items: list[InspirationResponse]
