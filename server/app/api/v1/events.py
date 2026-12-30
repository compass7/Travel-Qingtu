"""Batch analytics event ingestion endpoint (/v1/events)."""

from __future__ import annotations

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Response, status

from app.api.deps import get_current_user_id, get_event_service
from app.schemas.events import EventBatchRequest
from app.services.event_service import EventService

router = APIRouter(prefix="/events", tags=["events"])


@router.post(
    "",
    operation_id="ingestEvents",
    summary="Batch analytics event ingestion",
    status_code=status.HTTP_202_ACCEPTED,
)
async def ingest_events(
    body: EventBatchRequest,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    event_service: Annotated[EventService, Depends(get_event_service)],
) -> Response:
    """Accept a batch of 1-100 sanitized analytics events."""
    await event_service.ingest_batch(user_id=user_id, events=body.events)
    return Response(status_code=status.HTTP_202_ACCEPTED)
