"""Intent parsing request and response DTOs matching contracts/openapi.json."""

from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, ConfigDict, Field

from app.domain.models import TravelIntent


class ChatMessage(BaseModel):
    """Single message turn in multi-turn chat or voice transcript."""

    model_config = ConfigDict(extra="forbid")

    role: Literal["user", "assistant"]
    content: str = Field(min_length=1, max_length=1000)


class IntentParseRequest(BaseModel):
    """Request body for POST /v1/intent/parse."""

    model_config = ConfigDict(extra="forbid")

    messages: list[ChatMessage] = Field(min_length=1, max_length=30)


class IntentParseResponse(BaseModel):
    """Structured travel intent, missing required fields, and follow-up question."""

    model_config = ConfigDict(extra="forbid")

    intent: TravelIntent
    missing: list[str] = Field(default_factory=list)
    follow_up: str | None = None
