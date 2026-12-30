"""Destination cover media lookup and self-hosted WebP image serving (/v1/media/*)."""

from __future__ import annotations

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from fastapi.responses import FileResponse

from app.api.deps import get_current_user_id, get_media_service
from app.schemas.media import DestinationMediaResponse
from app.services.media_service import MediaService

router = APIRouter(prefix="/media", tags=["media"])


@router.get(
    "/destination",
    operation_id="getDestinationCover",
    summary="Resolve dual-size destination cover photo (960x360 hero + 200x200 thumb)",
)
async def get_destination_cover(
    q: Annotated[str, Query(min_length=1, max_length=80, description="目的地名称")],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    media_service: Annotated[MediaService, Depends(get_media_service)],
    landmark_hint: Annotated[str | None, Query(max_length=80)] = None,
) -> DestinationMediaResponse:
    """Resolve destination landmark cover via PG cache -> curated -> AMap -> fallback."""
    _ = user_id
    return await media_service.resolve_destination_cover(
        destination=q,
        landmark_hint=landmark_hint,
    )


@router.get(
    "/covers/{filename}",
    operation_id="getCoverImageFile",
    summary="Serve self-hosted dual-size WebP cover image",
)
async def get_cover_image_file(
    filename: str,
    media_service: Annotated[MediaService, Depends(get_media_service)],
) -> FileResponse:
    """Serve cached or curated WebP cover image with long cache headers and open CORS."""
    path = media_service.resolve_cover_file(filename)
    return FileResponse(
        path=path,
        media_type="image/webp",
        headers={
            "Cache-Control": "public, max-age=2592000, immutable",
            "Access-Control-Allow-Origin": "*",
        },
    )
