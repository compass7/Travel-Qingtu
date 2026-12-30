"""Authentication endpoints (/v1/auth/device, /sms/send, /phone, /refresh, /logout)."""

from __future__ import annotations

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Response, status

from app.api.deps import get_auth_service, get_current_user_id, get_optional_user_id
from app.schemas.auth import (
    DeviceAuthRequest,
    LogoutRequest,
    PhoneAuthRequest,
    PhoneAuthResponse,
    RefreshTokenRequest,
    SmsSendRequest,
    SmsSendResponse,
    TokenPairResponse,
)
from app.services.auth_service import AuthService

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post(
    "/device",
    operation_id="authDevice",
    summary="Register or login anonymous device account",
)
async def auth_device(
    body: DeviceAuthRequest,
    auth_service: Annotated[AuthService, Depends(get_auth_service)],
) -> TokenPairResponse:
    """Register or authenticate an anonymous device and issue JWT + refresh token."""
    return await auth_service.authenticate_device(device_id=body.device_id)


@router.post(
    "/sms/send",
    operation_id="authSmsSend",
    summary="Request a 6-digit SMS login code",
)
async def auth_sms_send(
    body: SmsSendRequest,
    auth_service: Annotated[AuthService, Depends(get_auth_service)],
) -> SmsSendResponse:
    """Validate phone number and dispatch SMS login code (MVP accepts any 6-digit code)."""
    return await auth_service.send_sms_code(phone=body.phone)


@router.post(
    "/phone",
    operation_id="authPhone",
    summary="Login or auto-register via phone and 6-digit code",
)
async def auth_phone(
    body: PhoneAuthRequest,
    auth_service: Annotated[AuthService, Depends(get_auth_service)],
    current_user_id: Annotated[UUID | None, Depends(get_optional_user_id)],
) -> PhoneAuthResponse:
    """Authenticate via mainland China phone + 6-digit code, merging active guest trips if any."""
    return await auth_service.authenticate_phone(
        phone=body.phone,
        code=body.code,
        device_id=body.device_id,
        consent_version=body.consent_version,
        current_user_id=current_user_id,
    )


@router.post(
    "/refresh",
    operation_id="authRefresh",
    summary="Rotate refresh token and issue new access token",
)
async def auth_refresh(
    body: RefreshTokenRequest,
    auth_service: Annotated[AuthService, Depends(get_auth_service)],
) -> TokenPairResponse:
    """Rotate refresh token and return a new token pair."""
    return await auth_service.rotate_refresh_token(raw_refresh_token=body.refresh_token)


@router.post(
    "/logout",
    operation_id="authLogout",
    summary="Revoke refresh token(s) on logout",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def auth_logout(
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    auth_service: Annotated[AuthService, Depends(get_auth_service)],
    body: LogoutRequest | None = None,
) -> Response:
    """Revoke provided refresh token or all active refresh tokens for the user."""
    await auth_service.logout(
        user_id=user_id,
        refresh_token=body.refresh_token if body is not None else None,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)
