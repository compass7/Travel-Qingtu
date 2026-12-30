"""Batch analytics event DTOs matching contracts/openapi.json."""

from __future__ import annotations

from typing import Any

from pydantic import BaseModel, ConfigDict, Field


class AnalyticsEvent(BaseModel):
    """Single client analytics event."""

    model_config = ConfigDict(extra="forbid")

    name: str = Field(min_length=1, max_length=100)
    props: dict[str, Any] = Field(default_factory=dict)


class EventBatchRequest(BaseModel):
    """Batch analytics ingestion payload (1-100 events)."""

    model_config = ConfigDict(extra="forbid")

    events: list[AnalyticsEvent] = Field(min_length=1, max_length=100)
