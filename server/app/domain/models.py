"""Pure Pydantic v2 domain models shared by LLM structured outputs and API."""

from __future__ import annotations

from datetime import date
from enum import StrEnum

from pydantic import BaseModel, ConfigDict, Field


class InputSource(StrEnum):
    """Original user input channel."""

    VOICE = "voice"
    TEXT = "text"


class TripStatus(StrEnum):
    """Lifecycle status of a trip."""

    GENERATING = "generating"
    READY = "ready"
    FAILED = "failed"


class JobStatus(StrEnum):
    """Lifecycle status of a generation job."""

    RUNNING = "running"
    SUCCEEDED = "succeeded"
    FAILED = "failed"
    CANCELED = "canceled"


class JobStage(StrEnum):
    """Pipeline stage values aligned with contracts/realtime-events.schema.json."""

    OUTLINE = "outline"
    DAYS = "days"
    VERIFY = "verify"
    TRANSIT = "transit"
    BUDGET = "budget"


class NodeCategory(StrEnum):
    """Semantic category for a timeline node."""

    SIGHT = "sight"
    FOOD = "food"
    TRANSIT = "transit"
    STAY = "stay"


class TravelIntent(BaseModel):
    """Structured travel intent parsed from chat or voice transcript."""

    model_config = ConfigDict(extra="forbid")

    destination: str | None = None
    days_count: int | None = Field(default=None, ge=1, le=10)
    start_date: date | None = None
    companions: str | None = None
    budget: int | None = Field(default=None, ge=0)
    rhythm: str | None = None
    styles: list[str] = Field(default_factory=list)
    constraints: list[str] = Field(default_factory=list)


class NodeAlternative(BaseModel):
    """Alternative suggestion for a timeline node."""

    model_config = ConfigDict(extra="forbid")

    title: str
    category: NodeCategory
    description: str | None = None
    duration_min: int | None = Field(default=None, ge=0)
    cost: int = Field(default=0, ge=0)


class NodeDraft(BaseModel):
    """Structured LLM output for a single itinerary node."""

    model_config = ConfigDict(extra="forbid")

    time: str
    category: NodeCategory
    title: str
    area: str | None = None
    desc: str
    duration_min: int = Field(ge=0)
    cost: int = Field(default=0, ge=0)
    alternatives: list[NodeAlternative] = Field(default_factory=list)


class DayOutline(BaseModel):
    """Outline plan for one day produced in stage 1."""

    model_config = ConfigDict(extra="forbid")

    day_num: int = Field(ge=1, le=10)
    theme: str
    area: str
    pace: str


class DayDraft(BaseModel):
    """Generated schedule for one day produced in stage 2."""

    model_config = ConfigDict(extra="forbid")

    day_num: int = Field(ge=1, le=10)
    title: str
    pace_note: str | None = None
    nodes: list[NodeDraft] = Field(min_length=1)


class PoiResult(BaseModel):
    """Normalized POI lookup result returned by MapsProvider."""

    model_config = ConfigDict(extra="forbid")

    found: bool
    poi_id: str | None = None
    name: str | None = None
    address: str | None = None
    lat: float | None = Field(default=None, ge=-90.0, le=90.0)
    lng: float | None = Field(default=None, ge=-180.0, le=180.0)
    city_code: str | None = None


class TransitEstimate(BaseModel):
    """Transit description and duration between adjacent nodes."""

    model_config = ConfigDict(extra="forbid")

    summary: str
    duration_min: int = Field(ge=0)
    estimated: bool = False
