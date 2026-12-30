"""User profile, persistent travel preferences, and saved inspirations service."""

from __future__ import annotations

from typing import Literal, cast
from uuid import UUID

from fastapi import status
from sqlalchemy import func, select
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError, ErrorCode
from app.db.models import Trip, User, UserInspiration, UserPreference
from app.schemas.me import (
    AvatarPreset,
    BudgetTierChoice,
    InspirationCreateRequest,
    InspirationListResponse,
    InspirationResponse,
    MeResponse,
    RhythmChoice,
    UserPreferencesPayload,
    UserProfilePatchRequest,
    UserProfileResponse,
    UserStatsResponse,
)

DEFAULT_STARTER_INSPIRATIONS: tuple[dict[str, object], ...] = (
    {
        "template_key": "fav-okinawa",
        "destination": "日本 · 冲绳",
        "days_count": 4,
        "budget": 8000,
        "companions": "情侣双人",
        "rhythm": "松弛慢游",
        "art_key": "custom",
        "tagline": "果冻海边发呆、落日咖啡与阿古猪料理",
        "styles": ["自然风光", "咖啡逛店", "地道美食"],
        "cover_image_url": "/v1/media/covers/curated_okinawa_hero.webp",
        "thumb_image_url": "/v1/media/covers/curated_okinawa_thumb.webp",
    },
    {
        "template_key": "fav-dali",
        "destination": "云南 · 大理",
        "days_count": 3,
        "budget": 3800,
        "companions": "好友结伴",
        "rhythm": "松弛慢游",
        "art_key": "dali",
        "tagline": "洱海骑行吹风、喜洲稻田咖啡与苍山脚下慢游",
        "styles": ["自然风光", "摄影出片", "咖啡逛店"],
        "cover_image_url": "/v1/media/covers/curated_dali_hero.webp",
        "thumb_image_url": "/v1/media/covers/curated_dali_thumb.webp",
    },
)


def mask_e164_phone(phone: str | None) -> str | None:
    """Mask an E.164 phone number (+8613800136620 -> 138****6620) for API responses."""
    if not phone:
        return None
    digits = phone[3:] if phone.startswith("+86") else phone
    if len(digits) == 11:
        return f"{digits[:3]}****{digits[7:]}"
    if len(digits) >= 7:
        return f"{digits[:3]}****{digits[-4:]}"
    return digits


async def seed_starter_inspirations(session: AsyncSession, *, user_id: UUID) -> None:
    """Idempotently seed the 2 curated starter inspirations for a user."""
    for item in DEFAULT_STARTER_INSPIRATIONS:
        stmt = (
            pg_insert(UserInspiration)
            .values(
                user_id=user_id,
                template_key=cast(str, item["template_key"]),
                destination=cast(str, item["destination"]),
                days_count=cast(int, item["days_count"]),
                budget=cast(int, item["budget"]),
                companions=cast(str, item["companions"]),
                rhythm=cast(str, item["rhythm"]),
                art_key=cast(str, item["art_key"]),
                tagline=cast(str, item["tagline"]),
                styles=list(cast(list[str], item["styles"])),
                cover_image_url=cast(str | None, item.get("cover_image_url")),
                thumb_image_url=cast(str | None, item.get("thumb_image_url")),
            )
            .on_conflict_do_nothing(
                index_elements=[UserInspiration.user_id, UserInspiration.template_key],
                index_where=UserInspiration.template_key.is_not(None),
            )
        )
        await session.execute(stmt)


class ProfileService:
    """Orchestrates /v1/me profile, persistent preferences, stats, and inspirations."""

    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def _require_user(self, user_id: UUID) -> User:
        user = (
            await self._session.execute(
                select(User).where(User.id == user_id, User.deleted_at.is_(None))
            )
        ).scalar_one_or_none()
        if user is None:
            raise AppError(
                status_code=status.HTTP_401_UNAUTHORIZED,
                code=ErrorCode.UNAUTHORIZED,
                message="账号不存在或已注销，请重新登录",
            )
        return user

    @staticmethod
    def _to_profile_dto(user: User) -> UserProfileResponse:
        auth_type: Literal["guest", "phone"] = "phone" if user.auth_type == "phone" else "guest"
        avatar = cast(AvatarPreset, user.avatar_preset)
        return UserProfileResponse(
            id=user.id,
            auth_type=auth_type,
            masked_phone=mask_e164_phone(user.phone),
            nickname=user.nickname,
            avatar_preset=avatar,
            consent_version=user.consent_version,
            created_at=user.created_at,
        )

    @staticmethod
    def _to_prefs_dto(row: UserPreference | None) -> UserPreferencesPayload:
        if row is None:
            return UserPreferencesPayload()
        return UserPreferencesPayload(
            default_rhythm=cast(RhythmChoice, row.default_rhythm),
            default_habits=list(row.default_habits),
            custom_habits=list(row.custom_habits),
            home_city=row.home_city,
            budget_tier=cast(BudgetTierChoice, row.budget_tier),
        )

    @staticmethod
    def _to_inspiration_dto(row: UserInspiration) -> InspirationResponse:
        return InspirationResponse(
            id=row.id,
            template_key=row.template_key,
            destination=row.destination,
            days_count=row.days_count,
            budget=row.budget,
            companions=row.companions,
            rhythm=row.rhythm,
            art_key=row.art_key,
            tagline=row.tagline,
            styles=list(row.styles),
            cover_image_url=row.cover_image_url,
            thumb_image_url=row.thumb_image_url,
            created_at=row.created_at,
        )

    async def get_me(self, *, user_id: UUID) -> MeResponse:
        """Return aggregated user profile, travel statistics, and preferences."""
        user = await self._require_user(user_id)
        prefs_row = await self._session.get(UserPreference, user_id)

        trips_agg = (
            await self._session.execute(
                select(
                    func.count(Trip.id),
                    func.coalesce(func.sum(Trip.days_count), 0),
                ).where(Trip.user_id == user_id, Trip.deleted_at.is_(None))
            )
        ).one()
        inspirations_count = int(
            (
                await self._session.execute(
                    select(func.count(UserInspiration.id)).where(UserInspiration.user_id == user_id)
                )
            ).scalar_one()
        )

        return MeResponse(
            profile=self._to_profile_dto(user),
            stats=UserStatsResponse(
                trips_count=int(trips_agg[0] or 0),
                inspirations_count=inspirations_count,
                total_planned_days=int(trips_agg[1] or 0),
            ),
            preferences=self._to_prefs_dto(prefs_row),
        )

    async def update_profile(
        self,
        *,
        user_id: UUID,
        patch: UserProfilePatchRequest,
    ) -> UserProfileResponse:
        """Update user nickname and/or avatar preset."""
        user = await self._require_user(user_id)
        if patch.nickname is not None:
            user.nickname = patch.nickname
        if patch.avatar_preset is not None:
            user.avatar_preset = patch.avatar_preset
        await self._session.commit()
        await self._session.refresh(user)
        return self._to_profile_dto(user)

    async def get_preferences(self, *, user_id: UUID) -> UserPreferencesPayload:
        """Return persistent user travel preferences (or defaults if unset)."""
        await self._require_user(user_id)
        row = await self._session.get(UserPreference, user_id)
        return self._to_prefs_dto(row)

    async def upsert_preferences(
        self,
        *,
        user_id: UUID,
        payload: UserPreferencesPayload,
    ) -> UserPreferencesPayload:
        """Atomically upsert user travel preferences."""
        await self._require_user(user_id)
        cleaned_default = [h.strip() for h in payload.default_habits if h.strip()]
        cleaned_custom = [h.strip() for h in payload.custom_habits if h.strip()]
        home_city = payload.home_city.strip() or "上海"

        stmt = (
            pg_insert(UserPreference)
            .values(
                user_id=user_id,
                default_rhythm=payload.default_rhythm,
                default_habits=cleaned_default,
                custom_habits=cleaned_custom,
                home_city=home_city,
                budget_tier=payload.budget_tier,
            )
            .on_conflict_do_update(
                index_elements=[UserPreference.user_id],
                set_={
                    "default_rhythm": payload.default_rhythm,
                    "default_habits": cleaned_default,
                    "custom_habits": cleaned_custom,
                    "home_city": home_city,
                    "budget_tier": payload.budget_tier,
                },
            )
        )
        await self._session.execute(stmt)
        await self._session.commit()
        row = await self._session.get(UserPreference, user_id)
        return self._to_prefs_dto(row)

    async def list_inspirations(self, *, user_id: UUID) -> InspirationListResponse:
        """List saved travel inspirations ordered newest-first."""
        await self._require_user(user_id)
        rows = (
            (
                await self._session.execute(
                    select(UserInspiration)
                    .where(UserInspiration.user_id == user_id)
                    .order_by(UserInspiration.created_at.desc())
                )
            )
            .scalars()
            .all()
        )
        return InspirationListResponse(items=[self._to_inspiration_dto(r) for r in rows])

    async def create_inspiration(
        self,
        *,
        user_id: UUID,
        req: InspirationCreateRequest,
    ) -> InspirationResponse:
        """Bookmark an inspiration route (idempotent when template_key matches)."""
        await self._require_user(user_id)

        if req.template_key:
            existing = (
                await self._session.execute(
                    select(UserInspiration).where(
                        UserInspiration.user_id == user_id,
                        UserInspiration.template_key == req.template_key,
                    )
                )
            ).scalar_one_or_none()
            if existing is not None:
                existing.destination = req.destination.strip()
                existing.days_count = req.days_count
                existing.budget = req.budget
                existing.companions = req.companions.strip()
                existing.rhythm = req.rhythm.strip()
                existing.art_key = req.art_key.strip()
                existing.tagline = req.tagline.strip()
                existing.styles = [s.strip() for s in req.styles if s.strip()]
                if req.cover_image_url is not None:
                    existing.cover_image_url = req.cover_image_url
                if req.thumb_image_url is not None:
                    existing.thumb_image_url = req.thumb_image_url
                await self._session.commit()
                await self._session.refresh(existing)
                return self._to_inspiration_dto(existing)

        row = UserInspiration(
            user_id=user_id,
            template_key=req.template_key,
            destination=req.destination.strip(),
            days_count=req.days_count,
            budget=req.budget,
            companions=req.companions.strip(),
            rhythm=req.rhythm.strip(),
            art_key=req.art_key.strip(),
            tagline=req.tagline.strip(),
            styles=[s.strip() for s in req.styles if s.strip()],
            cover_image_url=req.cover_image_url,
            thumb_image_url=req.thumb_image_url,
        )
        self._session.add(row)
        await self._session.commit()
        await self._session.refresh(row)
        return self._to_inspiration_dto(row)

    async def delete_inspiration(self, *, user_id: UUID, inspiration_id: UUID) -> None:
        """Delete a bookmarked inspiration belonging to the authenticated user."""
        row = (
            await self._session.execute(
                select(UserInspiration).where(
                    UserInspiration.id == inspiration_id,
                    UserInspiration.user_id == user_id,
                )
            )
        ).scalar_one_or_none()
        if row is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="未找到该收藏灵感",
            )
        await self._session.delete(row)
        await self._session.commit()

    async def restore_default_inspirations(self, *, user_id: UUID) -> InspirationListResponse:
        """Restore the curated starter inspirations without duplicating existing entries."""
        await self._require_user(user_id)
        await seed_starter_inspirations(self._session, user_id=user_id)
        await self._session.commit()
        return await self.list_inspirations(user_id=user_id)
