"""Destination cover media DTOs (/v1/media/*)."""

from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, ConfigDict


class DestinationMediaResponse(BaseModel):
    """Dual-size destination cover metadata for Hero (960x360) and Thumb (200x200) slots."""

    model_config = ConfigDict(extra="forbid")

    query_key: str
    cover_image_url: str | None = None
    thumb_image_url: str | None = None
    landmark_name: str | None = None
    source: Literal["curated", "amap", "fallback"] = "fallback"
