"""Async generation job endpoints: status polling, cancellation, and SSE stream."""

from __future__ import annotations

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Header
from fastapi.responses import StreamingResponse

from app.api.deps import get_current_user_id, get_job_service
from app.schemas.jobs import GenerationJobResponse
from app.services.job_service import JobService

router = APIRouter(prefix="/jobs", tags=["jobs"])


@router.get(
    "/{job_id}",
    operation_id="getJobStatus",
    summary="Poll job status (SSE disconnect fallback)",
)
async def get_job_status(
    job_id: UUID,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    job_service: Annotated[JobService, Depends(get_job_service)],
) -> GenerationJobResponse:
    """Return current job status and completed day numbers."""
    return await job_service.get_job(user_id=user_id, job_id=job_id)


@router.post(
    "/{job_id}/cancel",
    operation_id="cancelJob",
    summary="Cancel a running generation job",
)
async def cancel_job(
    job_id: UUID,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    job_service: Annotated[JobService, Depends(get_job_service)],
) -> GenerationJobResponse:
    """Cancel a running generation job."""
    return await job_service.cancel_job(user_id=user_id, job_id=job_id)


@router.get(
    "/{job_id}/events",
    operation_id="streamJobEvents",
    summary="Stream generation progress via Server-Sent Events (SSE)",
)
async def stream_job_events(
    job_id: UUID,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    job_service: Annotated[JobService, Depends(get_job_service)],
    last_event_id: Annotated[str | None, Header(alias="Last-Event-ID")] = None,
) -> StreamingResponse:
    """Stream persisted SSE events starting after Last-Event-ID."""
    cursor = 0
    if last_event_id is not None and last_event_id.isdigit():
        cursor = int(last_event_id)

    event_stream = job_service.stream_events(
        user_id=user_id,
        job_id=job_id,
        last_event_id=cursor,
    )
    return StreamingResponse(
        event_stream,
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache",
            "Connection": "keep-alive",
            "X-Accel-Buffering": "no",
        },
    )
