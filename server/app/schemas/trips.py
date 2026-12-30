"""Trip CRUD response DTOs matching contracts/openapi.json."""

from __future__ import annotations

from datetime import date, datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field

from app.domain.models import InputSource, NodeAlternative, NodeCategory, TripStatus


class TripNodeResponse(BaseModel):
    """Serialized timeline node returned inside TripDayResponse."""

    model_config = ConfigDict(extra="forbid")

    id: UUID
    position: int = Field(ge=0)
    start_time: str
    category: NodeCategory
    title: str
    area: str | None = None
    description: str | None = None
    duration_min: int | None = Field(default=None, ge=0)
    cost: int = Field(ge=0)
    transit_to_next: str | None = None
    transit_estimated: bool = False
    note: str | None = None
    poi_id: str | None = None
    lat: float | None = None
    lng: float | None = None
    verified: bool
    user_modified: bool
    alternatives: list[NodeAlternative] = Field(default_factory=list)


class TripDayResponse(BaseModel):
    """Serialized single day schedule inside TripDetailResponse."""

    model_config = ConfigDict(extra="forbid")

    id: UUID
    day_num: int = Field(ge=1, le=10)
    title: str
    area: str | None = None
    pace_note: str | None = None
    distance_note: str | None = None
    status: str = "ready"
    nodes: list[TripNodeResponse] = Field(default_factory=list)


class TripSummaryResponse(BaseModel):
    """Summary card representation returned by GET /v1/trips and restore."""

    model_config = ConfigDict(extra="forbid")

    id: UUID
    destination: str
    start_date: date | None = None
    days_count: int = Field(ge=1, le=10)
    companions: str
    rhythm: str
    budget: int = Field(ge=0)
    total_cost: int = Field(default=0, ge=0)
    is_domestic: bool = True
    input_source: InputSource
    tagline: str | None = None
    cover_image_url: str | None = None
    thumb_image_url: str | None = None
    status: TripStatus
    version: int = Field(ge=1)
    created_at: datetime


class TripDetailResponse(TripSummaryResponse):
    """Full itinerary response returned by GET /v1/trips/{trip_id}."""

    styles: list[str] = Field(default_factory=list)
    constraints: list[str] = Field(default_factory=list)
    raw_input: str | None = None
    days: list[TripDayResponse] = Field(default_factory=list)


class NodePatchRequest(BaseModel):
    """Patch fields on a node or swap it with an alternative."""

    model_config = ConfigDict(extra="forbid")

    start_time: str | None = None
    cost: int | None = Field(default=None, ge=0)
    note: str | None = Field(default=None, max_length=500)
    replace_with_alternative_index: int | None = Field(default=None, ge=0)


class NodeCreateRequest(BaseModel):
    """Add a custom node to a specific day."""

    model_config = ConfigDict(extra="forbid")

    start_time: str = Field(min_length=4, max_length=5)
    category: NodeCategory
    title: str = Field(min_length=1, max_length=120)
    description: str | None = Field(default=None, max_length=500)
    duration_min: int | None = Field(default=None, ge=0)
    cost: int = Field(default=0, ge=0)
    note: str | None = Field(default=None, max_length=500)


class ReorderNodesRequest(BaseModel):
    """Atomically reorder nodes within a day."""

    model_config = ConfigDict(extra="forbid")

    node_ids: list[UUID] = Field(min_length=1)


class AiEditRequest(BaseModel):
    """Natural language local edit instruction for a single day."""

    model_config = ConfigDict(extra="forbid")

    day_num: int = Field(ge=1, le=10)
    instruction: str = Field(min_length=1, max_length=500)


class AiEditResponse(BaseModel):
    """Result of applying incremental AI edits to one day."""

    model_config = ConfigDict(extra="forbid")

    version: int = Field(ge=1)
    undo_token: str
    day: TripDayResponse


class UndoRequest(BaseModel):
    """Request to undo the last AI edit using its persisted undo_token."""

    model_config = ConfigDict(extra="forbid")

    undo_token: str = Field(min_length=8, max_length=128)
