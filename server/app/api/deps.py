"""FastAPI Depends() factories wiring DB sessions, settings, providers, and services."""

from __future__ import annotations

from collections.abc import AsyncIterator
from typing import Annotated
from uuid import UUID

import httpx
from fastapi import Depends, Request, WebSocket, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker
from starlette.requests import HTTPConnection

from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode
from app.core.security import decode_access_token
from app.providers.asr.aliyun import AliyunAsrProvider
from app.providers.asr.base import AsrProvider
from app.providers.asr.dashscope import DashScopeAsrProvider
from app.providers.asr.fake import FakeAsrProvider
from app.providers.llm.base import LlmProvider
from app.providers.llm.deepseek import DeepSeekLlmProvider
from app.providers.llm.fake import FakeLlmProvider
from app.providers.llm.qwen import QwenLlmProvider
from app.providers.llm.resilient import FallbackLlmProvider
from app.providers.maps.amap import AmapMapsProvider
from app.providers.maps.base import MapsProvider
from app.providers.maps.fake import FakeMapsProvider
from app.providers.media.base import MediaStoreProvider
from app.providers.media.local import LocalMediaStoreProvider
from app.providers.sms.base import SmsProvider
from app.providers.sms.fake import AnySixDigitSmsProvider
from app.services.asr_service import AsrService
from app.services.auth_service import AuthService
from app.services.edit_service import EditService
from app.services.event_service import EventService
from app.services.health_service import HealthService
from app.services.intent_service import IntentService
from app.services.job_service import JobService
from app.services.media_service import MediaService
from app.services.profile_service import ProfileService
from app.services.quota_service import QuotaService
from app.services.trip_service import TripService

_bearer_scheme = HTTPBearer(auto_error=False)


async def get_db_session(connection: HTTPConnection) -> AsyncIterator[AsyncSession]:
    """Yield an AsyncSession for both HTTP Request and WebSocket connections."""
    session_factory: async_sessionmaker[AsyncSession] = connection.app.state.session_factory
    async with session_factory() as session:
        yield session


def get_llm_provider(
    request: Request,
    settings: Annotated[Settings, Depends(get_settings)],
) -> LlmProvider:
    """Resolve configured LLM provider with primary-to-backup fallback when keys exist."""
    if settings.llm_provider == "fake":
        return FakeLlmProvider()

    http_client: httpx.AsyncClient = request.app.state.http_client
    primary: LlmProvider
    if settings.llm_provider == "qwen" and settings.dashscope_api_key:
        primary = QwenLlmProvider(api_key=settings.dashscope_api_key, http_client=http_client)
    elif settings.llm_provider == "deepseek" and settings.deepseek_api_key:
        primary = DeepSeekLlmProvider(api_key=settings.deepseek_api_key, http_client=http_client)
    else:
        return FakeLlmProvider()

    if (
        settings.llm_fallback_provider == "deepseek"
        and settings.deepseek_api_key
        and settings.llm_provider != "deepseek"
    ):
        backup: LlmProvider = DeepSeekLlmProvider(
            api_key=settings.deepseek_api_key, http_client=http_client
        )
        return FallbackLlmProvider(
            primary=primary,
            fallback=backup,
            fallback_model=settings.llm_fallback_model,
        )
    if (
        settings.llm_fallback_provider == "qwen"
        and settings.dashscope_api_key
        and settings.llm_provider != "qwen"
    ):
        backup = QwenLlmProvider(api_key=settings.dashscope_api_key, http_client=http_client)
        return FallbackLlmProvider(
            primary=primary,
            fallback=backup,
            fallback_model=settings.llm_fallback_model,
        )
    return primary


def get_asr_provider(
    settings: Annotated[Settings, Depends(get_settings)],
) -> AsrProvider:
    """Resolve configured streaming ASR provider."""
    if settings.asr_provider == "dashscope" and settings.dashscope_api_key:
        return DashScopeAsrProvider(
            api_key=settings.dashscope_api_key,
            model=settings.dashscope_asr_model,
        )
    if (
        settings.asr_provider == "aliyun"
        and settings.aliyun_asr_app_key
        and settings.aliyun_asr_token
    ):
        return AliyunAsrProvider(
            app_key=settings.aliyun_asr_app_key,
            token=settings.aliyun_asr_token,
        )
    return FakeAsrProvider()


def get_maps_provider(
    request: Request,
    settings: Annotated[Settings, Depends(get_settings)],
) -> MapsProvider:
    """Resolve configured Maps/POI provider."""
    if settings.maps_provider == "amap" and settings.amap_web_key:
        http_client: httpx.AsyncClient = request.app.state.http_client
        return AmapMapsProvider(api_key=settings.amap_web_key, http_client=http_client)
    return FakeMapsProvider()


def get_sms_provider(
    settings: Annotated[Settings, Depends(get_settings)],
) -> SmsProvider:
    """Resolve configured SMS verification provider (MVP defaults to any 6-digit code)."""
    _ = settings
    return AnySixDigitSmsProvider()


def get_auth_service(
    session: Annotated[AsyncSession, Depends(get_db_session)],
    settings: Annotated[Settings, Depends(get_settings)],
    sms_provider: Annotated[SmsProvider, Depends(get_sms_provider)],
) -> AuthService:
    """Build AuthService wired with request DB session, settings, and SMS provider."""
    return AuthService(session=session, settings=settings, sms_provider=sms_provider)


def get_profile_service(
    session: Annotated[AsyncSession, Depends(get_db_session)],
) -> ProfileService:
    """Build ProfileService wired with request DB session."""
    return ProfileService(session=session)


def get_health_service(
    session: Annotated[AsyncSession, Depends(get_db_session)],
) -> HealthService:
    """Build HealthService wired with request DB session."""
    return HealthService(session=session)


def get_quota_service(
    session: Annotated[AsyncSession, Depends(get_db_session)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> QuotaService:
    """Build QuotaService wired with request DB session and settings."""
    return QuotaService(session=session, settings=settings)


def get_intent_service(
    session: Annotated[AsyncSession, Depends(get_db_session)],
    llm_provider: Annotated[LlmProvider, Depends(get_llm_provider)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> IntentService:
    """Build IntentService wired with DB session, LLM provider, and settings."""
    return IntentService(session=session, llm_provider=llm_provider, settings=settings)


def get_media_store_provider(request: Request) -> MediaStoreProvider:
    """Resolve local dual-size WebP media store backed by shared httpx client."""
    cached: MediaStoreProvider | None = getattr(request.app.state, "media_store", None)
    if cached is not None:
        return cached
    http_client: httpx.AsyncClient = request.app.state.http_client
    store = LocalMediaStoreProvider(http_client=http_client)
    request.app.state.media_store = store
    return store


def get_media_service(
    session: Annotated[AsyncSession, Depends(get_db_session)],
    maps_provider: Annotated[MapsProvider, Depends(get_maps_provider)],
    media_store: Annotated[MediaStoreProvider, Depends(get_media_store_provider)],
) -> MediaService:
    """Build MediaService wired with DB session, Maps provider, and local WebP store."""
    return MediaService(
        session=session,
        maps_provider=maps_provider,
        media_store=media_store,
    )


def get_trip_service(
    session: Annotated[AsyncSession, Depends(get_db_session)],
    media_store: Annotated[MediaStoreProvider, Depends(get_media_store_provider)],
) -> TripService:
    """Build TripService wired with request DB session and curated cover fallback."""
    return TripService(session=session, media_store=media_store)


def get_job_service(
    request: Request,
    session: Annotated[AsyncSession, Depends(get_db_session)],
    quota_service: Annotated[QuotaService, Depends(get_quota_service)],
    llm_provider: Annotated[LlmProvider, Depends(get_llm_provider)],
    maps_provider: Annotated[MapsProvider, Depends(get_maps_provider)],
    media_store: Annotated[MediaStoreProvider, Depends(get_media_store_provider)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> JobService:
    """Build JobService wired with session, session_factory, quota, LLM, Maps, and Media providers."""
    session_factory: async_sessionmaker[AsyncSession] = request.app.state.session_factory
    return JobService(
        session=session,
        session_factory=session_factory,
        quota_service=quota_service,
        llm_provider=llm_provider,
        maps_provider=maps_provider,
        media_store=media_store,
        settings=settings,
    )


def get_edit_service(
    session: Annotated[AsyncSession, Depends(get_db_session)],
    llm_provider: Annotated[LlmProvider, Depends(get_llm_provider)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> EditService:
    """Build EditService wired with DB session, LLM provider, and settings."""
    return EditService(session=session, llm_provider=llm_provider, settings=settings)


def get_event_service(
    session: Annotated[AsyncSession, Depends(get_db_session)],
) -> EventService:
    """Build EventService wired with request DB session."""
    return EventService(session=session)


def get_asr_service(
    asr_provider: Annotated[AsrProvider, Depends(get_asr_provider)],
    quota_service: Annotated[QuotaService, Depends(get_quota_service)],
) -> AsrService:
    """Build AsrService wired with streaming ASR provider and quota service."""
    return AsrService(asr_provider=asr_provider, quota_service=quota_service)


def get_ws_user_id(websocket: WebSocket, settings: Settings) -> UUID:
    """Authenticate WebSocket connection via Authorization Bearer header or ?token= query."""
    auth_header = websocket.headers.get("authorization", "")
    token = ""
    if auth_header.lower().startswith("bearer "):
        token = auth_header[7:].strip()
    elif "token" in websocket.query_params:
        token = websocket.query_params["token"].strip()

    if not token:
        raise AppError(
            status_code=status.HTTP_401_UNAUTHORIZED,
            code=ErrorCode.UNAUTHORIZED,
            message="请先登录",
        )
    return decode_access_token(token, settings)


def get_current_user_id(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer_scheme)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> UUID:
    """Authenticate Bearer JWT and return user UUID."""
    if credentials is None or not credentials.credentials:
        raise AppError(
            status_code=status.HTTP_401_UNAUTHORIZED,
            code=ErrorCode.UNAUTHORIZED,
            message="请先登录",
        )
    return decode_access_token(credentials.credentials, settings)


def get_optional_user_id(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer_scheme)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> UUID | None:
    """Optionally authenticate Bearer JWT; ignore missing or expired tokens during login merge."""
    if credentials is None or not credentials.credentials:
        return None
    try:
        return decode_access_token(credentials.credentials, settings)
    except AppError:
        return None
