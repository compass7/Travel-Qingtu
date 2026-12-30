"""User profile, preferences, quota summary, saved inspirations, and account deletion (/v1/me)."""

from __future__ import annotations

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Response, status

from app.api.deps import (
    get_auth_service,
    get_current_user_id,
    get_profile_service,
    get_quota_service,
)
from app.schemas.me import (
    InspirationCreateRequest,
    InspirationListResponse,
    InspirationResponse,
    MeResponse,
    QuotaSummaryResponse,
    UserPreferencesPayload,
    UserProfilePatchRequest,
    UserProfileResponse,
)
from app.services.auth_service import AuthService
from app.services.profile_service import ProfileService
from app.services.quota_service import QuotaService

router = APIRouter(prefix="/me", tags=["me"])


@router.get(
    "",
    operation_id="getMe",
    summary="Get aggregated profile, stats, and preferences",
)
async def get_me(
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    profile_service: Annotated[ProfileService, Depends(get_profile_service)],
) -> MeResponse:
    """Return current user's profile identity, travel stats, and default preferences."""
    return await profile_service.get_me(user_id=user_id)


@router.patch(
    "",
    operation_id="updateMe",
    summary="Update user nickname and/or avatar preset",
)
async def update_me(
    body: UserProfilePatchRequest,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    profile_service: Annotated[ProfileService, Depends(get_profile_service)],
) -> UserProfileResponse:
    """Partially update current user's nickname or avatar preset."""
    return await profile_service.update_profile(user_id=user_id, patch=body)


@router.get(
    "/preferences",
    operation_id="getMyPreferences",
    summary="Get user's default travel preferences",
)
async def get_my_preferences(
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    profile_service: Annotated[ProfileService, Depends(get_profile_service)],
) -> UserPreferencesPayload:
    """Return persistent default travel preferences."""
    return await profile_service.get_preferences(user_id=user_id)


@router.put(
    "/preferences",
    operation_id="putMyPreferences",
    summary="Upsert user's default travel preferences",
)
async def put_my_preferences(
    body: UserPreferencesPayload,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    profile_service: Annotated[ProfileService, Depends(get_profile_service)],
) -> UserPreferencesPayload:
    """Idempotently save persistent default travel preferences."""
    return await profile_service.upsert_preferences(user_id=user_id, payload=body)


@router.get(
    "/quota",
    operation_id="getMyQuota",
    summary="Get real-time daily AI quota usage and remaining counts",
)
async def get_my_quota(
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    quota_service: Annotated[QuotaService, Depends(get_quota_service)],
) -> QuotaSummaryResponse:
    """Return real-time daily AI quota balance for the Asia/Shanghai natural day."""
    return await quota_service.get_daily_summary(user_id=user_id)


@router.get(
    "/inspirations",
    operation_id="listMyInspirations",
    summary="List user's bookmarked travel inspirations",
)
async def list_my_inspirations(
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    profile_service: Annotated[ProfileService, Depends(get_profile_service)],
) -> InspirationListResponse:
    """List saved travel inspiration routes newest-first."""
    return await profile_service.list_inspirations(user_id=user_id)


@router.post(
    "/inspirations",
    operation_id="createMyInspiration",
    summary="Bookmark a travel inspiration route",
    status_code=status.HTTP_201_CREATED,
)
async def create_my_inspiration(
    body: InspirationCreateRequest,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    profile_service: Annotated[ProfileService, Depends(get_profile_service)],
) -> InspirationResponse:
    """Bookmark an inspiration route (idempotent when template_key matches)."""
    return await profile_service.create_inspiration(user_id=user_id, req=body)


@router.delete(
    "/inspirations/{inspiration_id}",
    operation_id="deleteMyInspiration",
    summary="Remove a bookmarked travel inspiration",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def delete_my_inspiration(
    inspiration_id: UUID,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    profile_service: Annotated[ProfileService, Depends(get_profile_service)],
) -> Response:
    """Delete a bookmarked inspiration belonging to the current user."""
    await profile_service.delete_inspiration(user_id=user_id, inspiration_id=inspiration_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post(
    "/inspirations/restore-defaults",
    operation_id="restoreDefaultInspirations",
    summary="Restore curated default travel inspirations",
)
async def restore_default_inspirations(
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    profile_service: Annotated[ProfileService, Depends(get_profile_service)],
) -> InspirationListResponse:
    """Restore curated starter travel inspirations without duplicating existing items."""
    return await profile_service.restore_default_inspirations(user_id=user_id)


@router.delete(
    "",
    operation_id="deleteMe",
    summary="Delete account and purge user data",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def delete_me(
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    auth_service: Annotated[AuthService, Depends(get_auth_service)],
) -> Response:
    """Delete current user account and cascade purge personal data."""
    await auth_service.delete_account(user_id=user_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
