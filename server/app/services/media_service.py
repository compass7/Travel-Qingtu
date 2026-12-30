"""Destination cover media resolution service (L1 PG cache -> L2 curated -> L3 AMap -> L4 fallback)."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Literal

import structlog
from fastapi import status
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError, ErrorCode
from app.db.models import DestinationMediaCache
from app.providers.maps.base import MapsProvider
from app.providers.media.base import MediaStoreProvider
from app.schemas.media import DestinationMediaResponse

logger = structlog.get_logger(__name__)

_OVERSEAS_HINTS = (
    "日本",
    "冲绳",
    "京都",
    "东京",
    "大阪",
    "冰岛",
    "瑞士",
    "泰国",
    "韩国",
    "法国",
    "英国",
    "美国",
    "澳大利亚",
    "新西兰",
    "新加坡",
    "马来西亚",
)


def normalize_destination_key(destination: str) -> str:
    """Extract normalized city/destination key from formatted strings like '云南 · 大理' -> '大理'."""
    cleaned = destination.strip()
    for sep in ("·", "•", "/", "-", " "):
        if sep in cleaned:
            tail = cleaned.rsplit(sep, 1)[-1].strip()
            if tail:
                return tail
    return cleaned


def infer_is_domestic(destination: str) -> bool:
    """Return True if destination is likely within Mainland China."""
    return not any(hint in destination for hint in _OVERSEAS_HINTS)


class MediaService:
    """Resolves and serves dual-size WebP destination covers (960x360 hero + 200x200 thumb)."""

    def __init__(
        self,
        *,
        session: AsyncSession,
        maps_provider: MapsProvider,
        media_store: MediaStoreProvider,
    ) -> None:
        self._session = session
        self._maps = maps_provider
        self._store = media_store

    async def resolve_destination_cover(
        self,
        *,
        destination: str,
        landmark_hint: str | None = None,
        is_domestic: bool | None = None,
    ) -> DestinationMediaResponse:
        """Resolve dual-size cover via L1 PG cache -> L2 curated -> L3 AMap -> L4 fallback."""
        key = normalize_destination_key(destination)
        if not key:
            return DestinationMediaResponse(query_key="", source="fallback")

        now = datetime.now(tz=UTC)

        # L1: PostgreSQL destination_media_cache lookup
        cached = await self._session.get(DestinationMediaCache, key)
        if cached is not None and cached.expires_at > now:
            hero_name = cached.hero_url.rsplit("/", 1)[-1]
            thumb_name = cached.thumb_url.rsplit("/", 1)[-1]
            if (
                self._store.resolve_file_path(hero_name) is not None
                and self._store.resolve_file_path(thumb_name) is not None
            ):
                src: Literal["curated", "amap", "fallback"] = (
                    "curated" if cached.source == "curated" else "amap"
                )
                return DestinationMediaResponse(
                    query_key=key,
                    cover_image_url=cached.hero_url,
                    thumb_image_url=cached.thumb_url,
                    landmark_name=cached.landmark_name,
                    source=src,
                )

        # L2: Curated popular-city library (covers top domestic + overseas hubs)
        curated = self._store.find_curated(destination) or self._store.find_curated(key)
        if curated is not None:
            await self._upsert_cache(
                query_key=key,
                hero_url=curated.hero_url,
                thumb_url=curated.thumb_url,
                landmark_name=curated.landmark_name,
                source="curated",
                source_url=None,
                ttl_days=365,
            )
            return DestinationMediaResponse(
                query_key=key,
                cover_image_url=curated.hero_url,
                thumb_image_url=curated.thumb_url,
                landmark_name=curated.landmark_name,
                source="curated",
            )

        # L3: Domestic long-tail city via AMap POI photos + Pillow dual-size WebP crop
        domestic = infer_is_domestic(destination) if is_domestic is None else is_domestic
        if domestic:
            try:
                landmark_name, candidate_urls = await self._maps.search_landmark_photos(
                    city=key,
                    landmark_hint=landmark_hint,
                )
                if candidate_urls:
                    stored = await self._store.download_and_store_variants(
                        cache_key=key,
                        candidate_urls=candidate_urls,
                    )
                    if stored is not None:
                        await self._upsert_cache(
                            query_key=key,
                            hero_url=stored.hero_url,
                            thumb_url=stored.thumb_url,
                            landmark_name=landmark_name,
                            source="amap",
                            source_url=stored.source_url,
                            ttl_days=30,
                        )
                        return DestinationMediaResponse(
                            query_key=key,
                            cover_image_url=stored.hero_url,
                            thumb_image_url=stored.thumb_url,
                            landmark_name=landmark_name,
                            source="amap",
                        )
            except Exception as exc:
                logger.warning("destination_cover_amap_failed", query_key=key, error=str(exc))

        # L4: Graceful fallback (client renders QtScenicArt SVG)
        return DestinationMediaResponse(
            query_key=key,
            cover_image_url=None,
            thumb_image_url=None,
            landmark_name=None,
            source="fallback",
        )

    def resolve_cover_file(self, filename: str) -> Path:
        """Resolve a self-hosted cover filename or raise 404 NOT_FOUND."""
        path = self._store.resolve_file_path(filename)
        if path is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code=ErrorCode.NOT_FOUND,
                message="封面图片不存在",
            )
        return path

    async def _upsert_cache(
        self,
        *,
        query_key: str,
        hero_url: str,
        thumb_url: str,
        landmark_name: str | None,
        source: Literal["curated", "amap"],
        source_url: str | None,
        ttl_days: int,
    ) -> None:
        expires_at = datetime.now(tz=UTC) + timedelta(days=ttl_days)
        stmt = (
            pg_insert(DestinationMediaCache)
            .values(
                query_key=query_key,
                hero_url=hero_url,
                thumb_url=thumb_url,
                landmark_name=landmark_name,
                source=source,
                source_url=source_url,
                expires_at=expires_at,
            )
            .on_conflict_do_update(
                index_elements=[DestinationMediaCache.query_key],
                set_={
                    "hero_url": hero_url,
                    "thumb_url": thumb_url,
                    "landmark_name": landmark_name,
                    "source": source,
                    "source_url": source_url,
                    "expires_at": expires_at,
                },
            )
        )
        await self._session.execute(stmt)
        await self._session.commit()
