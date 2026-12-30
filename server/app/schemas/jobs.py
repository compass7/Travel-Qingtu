"""Trip generation and async job DTOs matching contracts/openapi.json."""

from __future__ import annotations

from datetime import date
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field

from app.domain.models import InputSource, JobStage, JobStatus


class TripGenerateRequest(BaseModel):
    """Confirmed travel intent submitted to POST /v1/trips/generate."""

    model_config = ConfigDict(extra="forbid")

    destination: str = Field(min_length=1, max_length=120)
    days_count: int = Field(ge=1, le=10)
    start_date: date | None = None
    companions: str = Field(min_length=1, max_length=60)
    rhythm: str = Field(min_length=1, max_length=60)
    budget: int = Field(ge=0)
    styles: list[str] = Field(default_factory=list)
    constraints: list[str] = Field(default_factory=list)
    input_source: InputSource
    raw_input: str | None = Field(default=None, max_length=1000)


class TripGenerateResponse(BaseModel):
    """Accepted async generation job identifiers."""

    model_config = ConfigDict(extra="forbid")

    job_id: UUID
    trip_id: UUID


class GenerationJobResponse(BaseModel):
    """Job status payload returned by GET /v1/jobs/{job_id} and cancel."""

    model_config = ConfigDict(extra="forbid")

    id: UUID
    trip_id: UUID
    status: JobStatus
    stage: JobStage | None = None
    error_code: str | None = None
    completed_days: list[int] = Field(default_factory=list)
