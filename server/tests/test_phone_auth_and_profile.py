"""Tests for phone + any-6-digit SMS auth, logout, profile, preferences, quota, and inspirations."""

from __future__ import annotations

from datetime import UTC, date, datetime
from typing import Literal
from uuid import UUID, uuid4

import httpx
import pytest
from fastapi import status

from app.api.deps import (
    get_auth_service,
    get_current_user_id,
    get_profile_service,
    get_quota_service,
)
from app.core.config import Settings
from app.core.errors import AppError, ErrorCode
from app.core.security import create_access_token, generate_refresh_token
from app.main import create_app
from app.providers.sms.fake import AnySixDigitSmsProvider
from app.schemas.auth import PhoneAuthResponse, SmsSendResponse, UserProfileBrief
from app.schemas.me import (
    AvatarPreset,
    InspirationCreateRequest,
    InspirationListResponse,
    InspirationResponse,
    MeResponse,
    QuotaItemResponse,
    QuotaSummaryResponse,
    UserPreferencesPayload,
    UserProfilePatchRequest,
    UserProfileResponse,
    UserStatsResponse,
)
from app.services.auth_service import normalize_china_phone
from app.services.profile_service import mask_e164_phone


def test_phone_normalization_and_masking() -> None:
    assert normalize_china_phone("13800136620") == "+8613800136620"
    assert normalize_china_phone("+8613800136620") == "+8613800136620"
    assert mask_e164_phone("+8613800136620") == "138****6620"
    assert mask_e164_phone(None) is None

    with pytest.raises(AppError) as exc:
        normalize_china_phone("12345")
    assert exc.value.status_code == status.HTTP_422_UNPROCESSABLE_ENTITY


@pytest.mark.asyncio
async def test_any_six_digit_sms_provider() -> None:
    provider = AnySixDigitSmsProvider()
    await provider.send_code(phone_e164="+8613800136620")
    assert await provider.verify_code(phone_e164="+8613800136620", code="000000") is True
    assert await provider.verify_code(phone_e164="+8613800136620", code="987654") is True
    assert await provider.verify_code(phone_e164="+8613800136620", code="12345") is False
    assert await provider.verify_code(phone_e164="+8613800136620", code="12ab56") is False


class _InMemoryPhoneAuthService:
    def __init__(self) -> None:
        self._settings = Settings(jwt_secret="unit-test-secret-32-bytes-minimum!!")
        self._users: dict[str, UUID] = {}
        self.logged_out_users: list[UUID] = []

    async def send_sms_code(self, *, phone: str) -> SmsSendResponse:
        normalize_china_phone(phone)
        return SmsSendResponse(sent=True, cooldown_seconds=60)

    async def authenticate_phone(
        self,
        *,
        phone: str,
        code: str,
        device_id: str | None = None,
        consent_version: str | None = "2026-12",
        current_user_id: UUID | None = None,
    ) -> PhoneAuthResponse:
        _ = (code, device_id, consent_version)
        e164 = normalize_china_phone(phone)
        is_new = e164 not in self._users
        user_id = self._users.setdefault(e164, current_user_id or uuid4())
        access, ttl = create_access_token(user_id, self._settings)
        return PhoneAuthResponse(
            access_token=access,
            refresh_token=generate_refresh_token(),
            expires_in=ttl,
            user_id=user_id,
            is_new_user=is_new,
            merged_trips_count=1 if (not is_new and current_user_id is not None) else 0,
            user=UserProfileBrief(
                id=user_id,
                auth_type="phone",
                masked_phone=mask_e164_phone(e164),
                nickname="晴途旅行家",
                avatar_preset="bird",
            ),
        )

    async def logout(self, *, user_id: UUID, refresh_token: str | None = None) -> None:
        _ = refresh_token
        self.logged_out_users.append(user_id)


class _InMemoryProfileService:
    def __init__(self, user_id: UUID) -> None:
        self.user_id = user_id
        self.nickname = "晴途旅行家"
        self.avatar_preset: AvatarPreset = "bird"
        self.auth_type: Literal["guest", "phone"] = "phone"
        self.prefs = UserPreferencesPayload()
        self.inspirations: list[InspirationResponse] = [
            InspirationResponse(
                id=uuid4(),
                template_key="fav-okinawa",
                destination="日本 · 冲绳",
                days_count=4,
                budget=8000,
                companions="情侣双人",
                rhythm="松弛慢游",
                art_key="custom",
                tagline="果冻海边发呆、落日咖啡与阿古猪料理",
                styles=["自然风光", "咖啡逛店"],
                created_at=datetime.now(tz=UTC),
            )
        ]

    async def get_me(self, *, user_id: UUID) -> MeResponse:
        return MeResponse(
            profile=UserProfileResponse(
                id=user_id,
                auth_type=self.auth_type,
                masked_phone="138****6620",
                nickname=self.nickname,
                avatar_preset=self.avatar_preset,
                consent_version="2026-12",
                created_at=datetime.now(tz=UTC),
            ),
            stats=UserStatsResponse(
                trips_count=2,
                inspirations_count=len(self.inspirations),
                total_planned_days=7,
            ),
            preferences=self.prefs,
        )

    async def update_profile(
        self,
        *,
        user_id: UUID,
        patch: UserProfilePatchRequest,
    ) -> UserProfileResponse:
        if patch.nickname is not None:
            self.nickname = patch.nickname
        if patch.avatar_preset is not None:
            self.avatar_preset = patch.avatar_preset
        return UserProfileResponse(
            id=user_id,
            auth_type=self.auth_type,
            masked_phone="138****6620",
            nickname=self.nickname,
            avatar_preset=self.avatar_preset,
            consent_version="2026-12",
            created_at=datetime.now(tz=UTC),
        )

    async def get_preferences(self, *, user_id: UUID) -> UserPreferencesPayload:
        _ = user_id
        return self.prefs

    async def upsert_preferences(
        self,
        *,
        user_id: UUID,
        payload: UserPreferencesPayload,
    ) -> UserPreferencesPayload:
        _ = user_id
        self.prefs = payload
        return self.prefs

    async def list_inspirations(self, *, user_id: UUID) -> InspirationListResponse:
        _ = user_id
        return InspirationListResponse(items=list(self.inspirations))

    async def create_inspiration(
        self,
        *,
        user_id: UUID,
        req: InspirationCreateRequest,
    ) -> InspirationResponse:
        _ = user_id
        item = InspirationResponse(
            id=uuid4(),
            template_key=req.template_key,
            destination=req.destination,
            days_count=req.days_count,
            budget=req.budget,
            companions=req.companions,
            rhythm=req.rhythm,
            art_key=req.art_key,
            tagline=req.tagline,
            styles=list(req.styles),
            created_at=datetime.now(tz=UTC),
        )
        self.inspirations.insert(0, item)
        return item

    async def delete_inspiration(self, *, user_id: UUID, inspiration_id: UUID) -> None:
        _ = user_id
        before = len(self.inspirations)
        self.inspirations = [i for i in self.inspirations if i.id != inspiration_id]
        if len(self.inspirations) == before:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="未找到该收藏灵感",
            )

    async def restore_default_inspirations(self, *, user_id: UUID) -> InspirationListResponse:
        _ = user_id
        if not any(i.template_key == "fav-dali" for i in self.inspirations):
            self.inspirations.append(
                InspirationResponse(
                    id=uuid4(),
                    template_key="fav-dali",
                    destination="云南 · 大理",
                    days_count=3,
                    budget=3800,
                    companions="好友结伴",
                    rhythm="松弛慢游",
                    art_key="dali",
                    tagline="洱海骑行吹风",
                    styles=["自然风光"],
                    created_at=datetime.now(tz=UTC),
                )
            )
        return InspirationListResponse(items=list(self.inspirations))


class _InMemoryQuotaService:
    async def get_daily_summary(self, *, user_id: UUID) -> QuotaSummaryResponse:
        _ = user_id
        return QuotaSummaryResponse(
            day=date(2026, 12, 19),
            reset_at=datetime(2026, 12, 20, 0, 0, tzinfo=UTC),
            items=[
                QuotaItemResponse(
                    kind="generate",
                    label="AI 行程生成",
                    used=1,
                    limit=5,
                    remaining=4,
                ),
                QuotaItemResponse(
                    kind="ai_edit",
                    label="AI 追问局部微调",
                    used=2,
                    limit=30,
                    remaining=28,
                ),
                QuotaItemResponse(
                    kind="asr",
                    label="实时语音识别（≤60秒）",
                    used=0,
                    limit=30,
                    remaining=30,
                ),
            ],
        )


@pytest.mark.asyncio
async def test_phone_login_and_logout_endpoints() -> None:
    app = create_app()
    uid = uuid4()
    fake_auth = _InMemoryPhoneAuthService()
    app.dependency_overrides[get_auth_service] = lambda: fake_auth
    app.dependency_overrides[get_current_user_id] = lambda: uid

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        # 1. Request SMS code
        r_sms = await client.post("/v1/auth/sms/send", json={"phone": "13800136620"})
        assert r_sms.status_code == status.HTTP_200_OK
        assert r_sms.json() == {"sent": True, "cooldown_seconds": 60}

        # 2. Invalid code length fails with 422 VALIDATION_ERROR
        r_bad = await client.post(
            "/v1/auth/phone",
            json={"phone": "13800136620", "code": "123"},
        )
        assert r_bad.status_code == status.HTTP_422_UNPROCESSABLE_ENTITY
        assert r_bad.json()["error"]["code"] == ErrorCode.VALIDATION_ERROR

        # 3. Any 6-digit code succeeds and returns masked phone
        r_ok = await client.post(
            "/v1/auth/phone",
            json={"phone": "13800136620", "code": "654321", "consent_version": "2026-12"},
        )
        assert r_ok.status_code == status.HTTP_200_OK
        body = r_ok.json()
        assert body["user"]["masked_phone"] == "138****6620"
        assert body["user"]["auth_type"] == "phone"
        assert body["is_new_user"] is True

        # 4. Logout revokes session
        r_out = await client.post("/v1/auth/logout", json={})
        assert r_out.status_code == status.HTTP_204_NO_CONTENT
        assert uid in fake_auth.logged_out_users


@pytest.mark.asyncio
async def test_profile_preferences_quota_and_inspirations_endpoints() -> None:
    app = create_app()
    uid = uuid4()
    fake_profile = _InMemoryProfileService(uid)
    fake_quota = _InMemoryQuotaService()
    app.dependency_overrides[get_current_user_id] = lambda: uid
    app.dependency_overrides[get_profile_service] = lambda: fake_profile
    app.dependency_overrides[get_quota_service] = lambda: fake_quota

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        # GET /v1/me
        r_me = await client.get("/v1/me")
        assert r_me.status_code == status.HTTP_200_OK
        assert r_me.json()["profile"]["masked_phone"] == "138****6620"
        assert r_me.json()["stats"]["trips_count"] == 2

        # PATCH /v1/me
        r_patch = await client.patch(
            "/v1/me",
            json={"nickname": "林风", "avatar_preset": "ocean"},
        )
        assert r_patch.status_code == status.HTTP_200_OK
        assert r_patch.json()["nickname"] == "林风"
        assert r_patch.json()["avatar_preset"] == "ocean"

        # PUT /v1/me/preferences
        r_pref = await client.put(
            "/v1/me/preferences",
            json={
                "default_rhythm": "张弛有度",
                "default_habits": ["顺路少折返", "不吃辣"],
                "custom_habits": ["不吃辣"],
                "home_city": "杭州",
                "budget_tier": "精致轻奢",
            },
        )
        assert r_pref.status_code == status.HTTP_200_OK
        assert r_pref.json()["home_city"] == "杭州"

        # GET /v1/me/quota
        r_quota = await client.get("/v1/me/quota")
        assert r_quota.status_code == status.HTTP_200_OK
        assert r_quota.json()["items"][0]["remaining"] == 4

        # POST / GET / DELETE / restore inspirations
        r_add = await client.post(
            "/v1/me/inspirations",
            json={
                "template_key": "trip-kyoto",
                "destination": "日本 · 京都",
                "days_count": 5,
                "budget": 9500,
                "companions": "情侣双人",
                "rhythm": "松弛慢游",
                "art_key": "kyoto",
                "tagline": "鸭川散步与清晨清水寺",
                "styles": ["人文历史", "咖啡逛店"],
            },
        )
        assert r_add.status_code == status.HTTP_201_CREATED
        created_id = r_add.json()["id"]

        r_list = await client.get("/v1/me/inspirations")
        assert r_list.status_code == status.HTTP_200_OK
        assert len(r_list.json()["items"]) == 2

        r_del = await client.delete(f"/v1/me/inspirations/{created_id}")
        assert r_del.status_code == status.HTTP_204_NO_CONTENT

        r_restore = await client.post("/v1/me/inspirations/restore-defaults")
        assert r_restore.status_code == status.HTTP_200_OK
        assert any(i["template_key"] == "fav-dali" for i in r_restore.json()["items"])
