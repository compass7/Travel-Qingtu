"""POI verification with 30-day PostgreSQL poi_cache and graceful transit fallback."""

from __future__ import annotations

import asyncio
import math
from datetime import UTC, datetime, timedelta

from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.db.models import PoiCache
from app.domain.models import PoiResult, TransitEstimate
from app.providers.maps.base import MapsProvider

_POI_CACHE_TTL_DAYS = 30


def normalize_query(text: str) -> str:
    """Normalize POI city/query key for cache lookup."""
    return " ".join(text.strip().lower().split())


def haversine_km(origin: tuple[float, float], destination: tuple[float, float]) -> float:
    """Compute great-circle distance in kilometers between two (lat, lng) points."""
    lat1, lon1 = math.radians(origin[0]), math.radians(origin[1])
    lat2, lon2 = math.radians(destination[0]), math.radians(destination[1])
    dlat = lat2 - lat1
    dlon = lon2 - lon1
    a = math.sin(dlat / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin(dlon / 2) ** 2
    return 6371.0 * 2.0 * math.asin(min(1.0, math.sqrt(a)))


def estimate_straight_line_transit(
    origin: tuple[float, float],
    destination: tuple[float, float],
) -> TransitEstimate:
    """Fallback straight-line transit estimate when AMap routing is unavailable."""
    dist_km = haversine_km(origin, destination)
    if dist_km <= 1.5:
        minutes = max(5, round(dist_km / 4.2 * 60))
        return TransitEstimate(
            summary=f"步行约 {minutes} 分钟", duration_min=minutes, estimated=True
        )
    minutes = max(10, round(dist_km * 1.35 / 28.0 * 60))
    return TransitEstimate(summary=f"驾车约 {minutes} 分钟", duration_min=minutes, estimated=True)


class PoiVerifier:
    """Verifies POIs via 30-day PostgreSQL cache + semaphore-bounded MapsProvider."""

    def __init__(
        self,
        *,
        maps_provider: MapsProvider,
        max_concurrency: int = 8,
    ) -> None:
        self._maps = maps_provider
        self._semaphore = asyncio.Semaphore(max_concurrency)

    async def lookup_poi(
        self,
        *,
        session: AsyncSession | None,
        city: str,
        query: str,
        is_domestic: bool,
    ) -> PoiResult:
        """Skip overseas POIs; otherwise check poi_cache then MapsProvider with graceful fallback."""
        if not is_domestic:
            return PoiResult(found=False)

        norm_city = normalize_query(city)
        norm_query = normalize_query(query)
        now = datetime.now(tz=UTC)

        if session is not None:
            cached = await session.execute(
                select(PoiCache).where(
                    PoiCache.city == norm_city,
                    PoiCache.query == norm_query,
                    PoiCache.expires_at > now,
                )
            )
            row = cached.scalar_one_or_none()
            if row is not None:
                return PoiResult.model_validate(row.payload)

        try:
            async with self._semaphore:
                result = await self._maps.search_poi(city=city, query=query)
        except Exception:
            return PoiResult(found=False)

        if session is not None:
            expires_at = now + timedelta(days=_POI_CACHE_TTL_DAYS)
            stmt = (
                pg_insert(PoiCache)
                .values(
                    city=norm_city,
                    query=norm_query,
                    payload=result.model_dump(mode="json"),
                    expires_at=expires_at,
                )
                .on_conflict_do_update(
                    index_elements=[PoiCache.city, PoiCache.query],
                    set_={
                        "payload": result.model_dump(mode="json"),
                        "expires_at": expires_at,
                    },
                )
            )
            await session.execute(stmt)
            await session.commit()

        return result

    async def estimate_transit(
        self,
        *,
        origin: tuple[float, float],
        destination: tuple[float, float],
    ) -> TransitEstimate:
        """Call MapsProvider for transit duration; fall back to Haversine straight-line estimate."""
        try:
            async with self._semaphore:
                return await self._maps.estimate_transit(origin=origin, destination=destination)
        except Exception:
            return estimate_straight_line_transit(origin, destination)
