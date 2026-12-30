"""Trip CRUD, node micro-editing, AI local edit, undo, and text export endpoints (/v1/trips)."""

from __future__ import annotations

from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Header, Path, Query, Response, status
from fastapi.responses import PlainTextResponse

from app.api.deps import (
    get_current_user_id,
    get_edit_service,
    get_job_service,
    get_quota_service,
    get_trip_service,
)
from app.schemas.jobs import TripGenerateRequest, TripGenerateResponse
from app.schemas.trips import (
    AiEditRequest,
    AiEditResponse,
    NodeCreateRequest,
    NodePatchRequest,
    ReorderNodesRequest,
    TripDetailResponse,
    TripSummaryResponse,
    UndoRequest,
)
from app.services.edit_service import EditService
from app.services.job_service import JobService
from app.services.quota_service import QuotaService
from app.services.trip_service import TripService, parse_if_match_version

router = APIRouter(prefix="/trips", tags=["trips"])


@router.post(
    "/generate",
    operation_id="generateTrip",
    summary="Submit confirmed intent to create an async trip generation job",
    status_code=status.HTTP_202_ACCEPTED,
)
async def generate_trip(
    body: TripGenerateRequest,
    idempotency_key: Annotated[str, Header(alias="Idempotency-Key", min_length=8, max_length=128)],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    job_service: Annotated[JobService, Depends(get_job_service)],
) -> TripGenerateResponse:
    """Submit a confirmed travel intent with Idempotency-Key to start async generation."""
    return await job_service.submit_generation(
        user_id=user_id,
        idempotency_key=idempotency_key,
        req=body,
    )


@router.get(
    "",
    operation_id="listTrips",
    summary="List active (non-deleted) trips for current user",
)
async def list_trips(
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    trip_service: Annotated[TripService, Depends(get_trip_service)],
) -> list[TripSummaryResponse]:
    """Return active trips ordered by newest first."""
    return await trip_service.list_trips(user_id=user_id)


@router.get(
    "/{trip_id}",
    operation_id="getTrip",
    summary="Get full trip detail including days and nodes",
)
async def get_trip(
    trip_id: UUID,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    trip_service: Annotated[TripService, Depends(get_trip_service)],
) -> TripDetailResponse:
    """Return full trip detail including days and timeline nodes."""
    return await trip_service.get_trip(user_id=user_id, trip_id=trip_id)


@router.delete(
    "/{trip_id}",
    operation_id="deleteTrip",
    summary="Soft-delete a trip (restorable)",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def delete_trip(
    trip_id: UUID,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    trip_service: Annotated[TripService, Depends(get_trip_service)],
) -> Response:
    """Soft-delete a trip so the user can undo within 30 days."""
    await trip_service.soft_delete_trip(user_id=user_id, trip_id=trip_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post(
    "/{trip_id}/restore",
    operation_id="restoreTrip",
    summary="Undo soft-delete of a trip",
)
async def restore_trip(
    trip_id: UUID,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    trip_service: Annotated[TripService, Depends(get_trip_service)],
) -> TripSummaryResponse:
    """Restore a previously soft-deleted trip."""
    return await trip_service.restore_trip(user_id=user_id, trip_id=trip_id)


@router.patch(
    "/{trip_id}/nodes/{node_id}",
    operation_id="updateNode",
    summary="Update node fields or swap with an alternative",
)
async def update_node(
    trip_id: UUID,
    node_id: UUID,
    body: NodePatchRequest,
    if_match: Annotated[str, Header(alias="If-Match")],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    trip_service: Annotated[TripService, Depends(get_trip_service)],
) -> TripDetailResponse:
    """Update a node's time/cost/note or swap with an alternative under If-Match."""
    return await trip_service.update_node(
        user_id=user_id,
        trip_id=trip_id,
        node_id=node_id,
        expected_version=parse_if_match_version(if_match),
        patch=body,
    )


@router.delete(
    "/{trip_id}/nodes/{node_id}",
    operation_id="deleteNode",
    summary="Delete a node from a day",
)
async def delete_node(
    trip_id: UUID,
    node_id: UUID,
    if_match: Annotated[str, Header(alias="If-Match")],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    trip_service: Annotated[TripService, Depends(get_trip_service)],
) -> TripDetailResponse:
    """Delete a node while keeping at least 1 node per day."""
    return await trip_service.delete_node(
        user_id=user_id,
        trip_id=trip_id,
        node_id=node_id,
        expected_version=parse_if_match_version(if_match),
    )


@router.post(
    "/{trip_id}/days/{day_num}/nodes",
    operation_id="createNode",
    summary="Add a custom node to a day",
    status_code=status.HTTP_201_CREATED,
)
async def create_node(
    trip_id: UUID,
    day_num: Annotated[int, Path(ge=1, le=10)],
    body: NodeCreateRequest,
    if_match: Annotated[str, Header(alias="If-Match")],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    trip_service: Annotated[TripService, Depends(get_trip_service)],
) -> TripDetailResponse:
    """Append a custom user node to the specified day."""
    return await trip_service.create_node(
        user_id=user_id,
        trip_id=trip_id,
        day_num=day_num,
        expected_version=parse_if_match_version(if_match),
        payload=body,
    )


@router.post(
    "/{trip_id}/days/{day_num}/reorder",
    operation_id="reorderDayNodes",
    summary="Reorder nodes within a day atomically",
)
async def reorder_day_nodes(
    trip_id: UUID,
    day_num: Annotated[int, Path(ge=1, le=10)],
    body: ReorderNodesRequest,
    if_match: Annotated[str, Header(alias="If-Match")],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    trip_service: Annotated[TripService, Depends(get_trip_service)],
) -> TripDetailResponse:
    """Reorder all nodes in a day atomically."""
    return await trip_service.reorder_day_nodes(
        user_id=user_id,
        trip_id=trip_id,
        day_num=day_num,
        expected_version=parse_if_match_version(if_match),
        node_ids=body.node_ids,
    )


@router.post(
    "/{trip_id}/days/{day_num}/shuffle",
    operation_id="shuffleDay",
    summary="Swap day nodes with alternative suggestions",
)
async def shuffle_day(
    trip_id: UUID,
    day_num: Annotated[int, Path(ge=1, le=10)],
    if_match: Annotated[str, Header(alias="If-Match")],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    trip_service: Annotated[TripService, Depends(get_trip_service)],
) -> TripDetailResponse:
    """Swap non-user-modified nodes in a day with alternative suggestions."""
    return await trip_service.shuffle_day(
        user_id=user_id,
        trip_id=trip_id,
        day_num=day_num,
        expected_version=parse_if_match_version(if_match),
    )


@router.post(
    "/{trip_id}/ai-edit",
    operation_id="aiEditTrip",
    summary="Apply incremental AI edits to a single day",
)
async def ai_edit_trip(
    trip_id: UUID,
    body: AiEditRequest,
    if_match: Annotated[str, Header(alias="If-Match")],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    quota_service: Annotated[QuotaService, Depends(get_quota_service)],
    edit_service: Annotated[EditService, Depends(get_edit_service)],
) -> AiEditResponse:
    """Consume ai_edit quota and apply minimal-context AI incremental edits."""
    await quota_service.consume(user_id=user_id, kind="ai_edit")
    return await edit_service.apply_ai_edit(
        user_id=user_id,
        trip_id=trip_id,
        day_num=body.day_num,
        instruction=body.instruction,
        expected_version=parse_if_match_version(if_match),
    )


@router.post(
    "/{trip_id}/undo",
    operation_id="undoTripEdit",
    summary="Undo last AI edit using undo_token",
)
async def undo_trip_edit(
    trip_id: UUID,
    body: UndoRequest,
    if_match: Annotated[str, Header(alias="If-Match")],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    edit_service: Annotated[EditService, Depends(get_edit_service)],
) -> TripDetailResponse:
    """Restore the pre-edit snapshot associated with undo_token."""
    return await edit_service.undo_edit(
        user_id=user_id,
        trip_id=trip_id,
        expected_version=parse_if_match_version(if_match),
        undo_token=body.undo_token,
    )


@router.get(
    "/{trip_id}/export",
    operation_id="exportTrip",
    summary="Export trip as plain text",
    response_class=PlainTextResponse,
)
async def export_trip(
    trip_id: UUID,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    trip_service: Annotated[TripService, Depends(get_trip_service)],
    format_: Annotated[Literal["text"], Query(alias="format")] = "text",
) -> PlainTextResponse:
    """Export the full itinerary as UTF-8 plain text."""
    _ = format_
    content = await trip_service.export_trip_text(user_id=user_id, trip_id=trip_id)
    return PlainTextResponse(content=content, media_type="text/plain; charset=utf-8")
