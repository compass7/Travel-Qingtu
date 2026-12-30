"""Device guest authentication, phone + 6-digit SMS login, and refresh token rotation service."""

from __future__ import annotations

import re
from datetime import UTC, datetime, timedelta
from typing import Literal
from uuid import UUID

from fastapi import status
from sqlalchemy import func, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings
from app.core.errors import AppError, ErrorCode
from app.core.security import create_access_token, generate_refresh_token, hash_token
from app.db.models import RefreshToken, Trip, User, UserInspiration, UserPreference
from app.providers.sms.base import SmsProvider
from app.providers.sms.fake import AnySixDigitSmsProvider
from app.schemas.auth import (
    PhoneAuthResponse,
    SmsSendResponse,
    TokenPairResponse,
    UserProfileBrief,
)
from app.services.profile_service import mask_e164_phone, seed_starter_inspirations

_CHINA_PHONE_RE = re.compile(r"^1[3-9]\d{9}$")


def normalize_china_phone(raw_phone: str) -> str:
    """Validate and normalize a mainland China 11-digit phone number to E.164 (+86...)."""
    cleaned = raw_phone.strip()
    if cleaned.startswith("+86"):
        cleaned = cleaned[3:]
    if not _CHINA_PHONE_RE.fullmatch(cleaned):
        raise AppError(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            code=ErrorCode.VALIDATION_ERROR,
            message="请输入正确的 11 位中国大陆手机号",
        )
    return f"+86{cleaned}"


class AuthService:
    """Handles guest device auth, phone SMS login/merge, logout, and refresh rotation."""

    def __init__(
        self,
        session: AsyncSession,
        settings: Settings,
        sms_provider: SmsProvider | None = None,
    ) -> None:
        self._session = session
        self._settings = settings
        self._sms_provider: SmsProvider = sms_provider or AnySixDigitSmsProvider()

    async def authenticate_device(self, *, device_id: str) -> TokenPairResponse:
        """Upsert anonymous device user and issue a fresh token pair."""
        result = await self._session.execute(
            select(User).where(User.device_id == device_id, User.deleted_at.is_(None))
        )
        user = result.scalar_one_or_none()
        if user is None:
            user = User(device_id=device_id, auth_type="guest", nickname="晴途游客")
            self._session.add(user)
            await self._session.flush()
            await seed_starter_inspirations(self._session, user_id=user.id)

        token_pair = await self._issue_token_pair(user.id)
        await self._session.commit()
        return token_pair

    async def send_sms_code(self, *, phone: str) -> SmsSendResponse:
        """Validate phone format and dispatch SMS verification code via configured provider."""
        e164 = normalize_china_phone(phone)
        await self._sms_provider.send_code(phone_e164=e164)
        return SmsSendResponse(sent=True, cooldown_seconds=self._settings.sms_cooldown_seconds)

    async def authenticate_phone(
        self,
        *,
        phone: str,
        code: str,
        device_id: str | None = None,
        consent_version: str | None = "2026-12",
        current_user_id: UUID | None = None,
    ) -> PhoneAuthResponse:
        """Login or auto-register via phone + 6-digit code, merging guest trips when present."""
        if (
            self._settings.app_env == "prod"
            and self._settings.sms_verification_mode == "any_6_digits"
            and not self._settings.allow_any_sms_code_in_prod
        ):
            raise AppError(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                code=ErrorCode.INTERNAL_ERROR,
                message="生产环境尚未配置短信验证服务",
            )

        e164 = normalize_china_phone(phone)
        valid = await self._sms_provider.verify_code(phone_e164=e164, code=code)
        if not valid:
            raise AppError(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                code=ErrorCode.VALIDATION_ERROR,
                message="请输入 6 位数字验证码",
            )

        now = datetime.now(tz=UTC)
        phone_user = (
            await self._session.execute(
                select(User).where(User.phone == e164, User.deleted_at.is_(None))
            )
        ).scalar_one_or_none()

        guest_user: User | None = None
        if current_user_id is not None:
            candidate = (
                await self._session.execute(
                    select(User).where(User.id == current_user_id, User.deleted_at.is_(None))
                )
            ).scalar_one_or_none()
            if candidate is not None and candidate.phone is None:
                guest_user = candidate
        if guest_user is None and device_id:
            candidate = (
                await self._session.execute(
                    select(User).where(User.device_id == device_id, User.deleted_at.is_(None))
                )
            ).scalar_one_or_none()
            if candidate is not None and candidate.phone is None:
                guest_user = candidate

        is_new_user = False
        merged_trips_count = 0

        if phone_user is None:
            is_new_user = True
            if guest_user is not None:
                # Case 2: Upgrade guest device user in place (zero data migration).
                guest_user.phone = e164
                guest_user.auth_type = "phone"
                if guest_user.nickname == "晴途游客":
                    guest_user.nickname = "晴途旅行家"
                if consent_version:
                    guest_user.consent_version = consent_version
                    guest_user.consented_at = now
                target_user = guest_user
            else:
                # Case 1: Brand-new phone user without prior guest record.
                # Clear device_id if already bound to another active user to avoid unique conflict.
                assign_device_id = device_id
                if assign_device_id:
                    owner = (
                        await self._session.execute(
                            select(User.id).where(User.device_id == assign_device_id)
                        )
                    ).scalar_one_or_none()
                    if owner is not None:
                        assign_device_id = None
                target_user = User(
                    device_id=assign_device_id,
                    phone=e164,
                    auth_type="phone",
                    nickname="晴途旅行家",
                    avatar_preset="bird",
                    consent_version=consent_version,
                    consented_at=now if consent_version else None,
                )
                self._session.add(target_user)
                await self._session.flush()
                await seed_starter_inspirations(self._session, user_id=target_user.id)
        else:
            target_user = phone_user
            if target_user.auth_type != "phone":
                target_user.auth_type = "phone"
            if consent_version:
                target_user.consent_version = consent_version
                target_user.consented_at = now

            # Case 3: Cross-device login with an active anonymous guest session -> merge data.
            if guest_user is not None and guest_user.id != target_user.id:
                merged_trips_count = await self._merge_guest_into_user(
                    guest_user=guest_user,
                    target_user=target_user,
                    now=now,
                )

        token_pair = await self._issue_token_pair(target_user.id)
        await self._session.commit()
        await self._session.refresh(target_user)

        auth_type: Literal["guest", "phone"] = (
            "phone" if target_user.auth_type == "phone" else "guest"
        )
        return PhoneAuthResponse(
            access_token=token_pair.access_token,
            refresh_token=token_pair.refresh_token,
            expires_in=token_pair.expires_in,
            user_id=target_user.id,
            is_new_user=is_new_user,
            merged_trips_count=merged_trips_count,
            user=UserProfileBrief(
                id=target_user.id,
                auth_type=auth_type,
                masked_phone=mask_e164_phone(target_user.phone),
                nickname=target_user.nickname,
                avatar_preset=target_user.avatar_preset,
            ),
        )

    async def _merge_guest_into_user(
        self,
        *,
        guest_user: User,
        target_user: User,
        now: datetime,
    ) -> int:
        """Reassign trips and non-duplicate inspirations from guest_user to target_user."""
        trip_count = int(
            (
                await self._session.execute(
                    select(func.count(Trip.id)).where(
                        Trip.user_id == guest_user.id,
                        Trip.deleted_at.is_(None),
                    )
                )
            ).scalar_one()
        )
        await self._session.execute(
            update(Trip).where(Trip.user_id == guest_user.id).values(user_id=target_user.id)
        )

        # Merge non-duplicate inspirations (skip template_keys already owned by target_user).
        existing_keys = set(
            (
                await self._session.execute(
                    select(UserInspiration.template_key).where(
                        UserInspiration.user_id == target_user.id,
                        UserInspiration.template_key.is_not(None),
                    )
                )
            )
            .scalars()
            .all()
        )
        guest_inspirations = (
            (
                await self._session.execute(
                    select(UserInspiration).where(UserInspiration.user_id == guest_user.id)
                )
            )
            .scalars()
            .all()
        )
        for insp in guest_inspirations:
            if insp.template_key is not None and insp.template_key in existing_keys:
                await self._session.delete(insp)
            else:
                insp.user_id = target_user.id

        # Carry over guest preferences only if target user has not customized preferences yet.
        target_prefs = await self._session.get(UserPreference, target_user.id)
        guest_prefs = await self._session.get(UserPreference, guest_user.id)
        if target_prefs is None and guest_prefs is not None:
            copied = UserPreference(
                user_id=target_user.id,
                default_rhythm=guest_prefs.default_rhythm,
                default_habits=list(guest_prefs.default_habits),
                custom_habits=list(guest_prefs.custom_habits),
                home_city=guest_prefs.home_city,
                budget_tier=guest_prefs.budget_tier,
            )
            self._session.add(copied)

        await self._session.execute(
            update(RefreshToken)
            .where(RefreshToken.user_id == guest_user.id, RefreshToken.revoked_at.is_(None))
            .values(revoked_at=now)
        )
        await self._session.flush()
        await self._session.delete(guest_user)
        return trip_count

    async def logout(self, *, user_id: UUID, refresh_token: str | None = None) -> None:
        """Revoke the provided refresh token, or all active refresh tokens for the user."""
        now = datetime.now(tz=UTC)
        stmt = update(RefreshToken).where(
            RefreshToken.user_id == user_id,
            RefreshToken.revoked_at.is_(None),
        )
        if refresh_token:
            stmt = stmt.where(RefreshToken.token_hash == hash_token(refresh_token))
        await self._session.execute(stmt.values(revoked_at=now))
        await self._session.commit()

    async def rotate_refresh_token(self, *, raw_refresh_token: str) -> TokenPairResponse:
        """Validate, revoke, and rotate a refresh token with replay protection."""
        token_hash = hash_token(raw_refresh_token)
        result = await self._session.execute(
            select(RefreshToken).where(RefreshToken.token_hash == token_hash).with_for_update()
        )
        stored = result.scalar_one_or_none()
        now = datetime.now(tz=UTC)

        if stored is None:
            raise AppError(
                status_code=status.HTTP_401_UNAUTHORIZED,
                code=ErrorCode.UNAUTHORIZED,
                message="刷新令牌无效，请重新登录",
            )

        # Replay detection: if a revoked token is reused, revoke all active tokens for that user.
        if stored.revoked_at is not None:
            await self._session.execute(
                update(RefreshToken)
                .where(
                    RefreshToken.user_id == stored.user_id,
                    RefreshToken.revoked_at.is_(None),
                )
                .values(revoked_at=now)
            )
            await self._session.commit()
            raise AppError(
                status_code=status.HTTP_401_UNAUTHORIZED,
                code=ErrorCode.UNAUTHORIZED,
                message="检测到令牌异常复用，请重新登录",
            )

        if stored.expires_at <= now:
            stored.revoked_at = now
            await self._session.commit()
            raise AppError(
                status_code=status.HTTP_401_UNAUTHORIZED,
                code=ErrorCode.UNAUTHORIZED,
                message="登录凭证已过期，请重新登录",
            )

        new_raw = generate_refresh_token()
        new_row = RefreshToken(
            user_id=stored.user_id,
            token_hash=hash_token(new_raw),
            expires_at=now + timedelta(days=self._settings.jwt_refresh_ttl_days),
        )
        self._session.add(new_row)
        await self._session.flush()

        stored.revoked_at = now
        stored.replaced_by = new_row.id

        access_token, expires_in = create_access_token(stored.user_id, self._settings)
        await self._session.commit()
        return TokenPairResponse(
            access_token=access_token,
            refresh_token=new_raw,
            expires_in=expires_in,
            user_id=stored.user_id,
        )

    async def delete_account(self, *, user_id: UUID) -> None:
        """Delete user row, triggering ON DELETE CASCADE on personal data and SET NULL on telemetry."""
        user = await self._session.get(User, user_id)
        if user is not None:
            await self._session.delete(user)
            await self._session.commit()

    async def _issue_token_pair(self, user_id: UUID) -> TokenPairResponse:
        now = datetime.now(tz=UTC)
        raw_refresh = generate_refresh_token()
        refresh_row = RefreshToken(
            user_id=user_id,
            token_hash=hash_token(raw_refresh),
            expires_at=now + timedelta(days=self._settings.jwt_refresh_ttl_days),
        )
        self._session.add(refresh_row)
        await self._session.flush()

        access_token, expires_in = create_access_token(user_id, self._settings)
        return TokenPairResponse(
            access_token=access_token,
            refresh_token=raw_refresh,
            expires_in=expires_in,
            user_id=user_id,
        )
