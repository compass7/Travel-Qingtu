"""Deterministic offline FakeMapsProvider for local dev and tests."""

from __future__ import annotations

from app.domain.models import PoiResult, TransitEstimate


class FakeMapsProvider:
    """Returns deterministic verified POI and transit results without network calls."""

    async def search_poi(self, *, city: str, query: str) -> PoiResult:
        return PoiResult(
            found=True,
            poi_id=f"FAKE-{abs(hash((city, query))) % 100000:05d}",
            name=query,
            address=f"{city}核心景区",
            lat=25.7024,
            lng=100.1846,
            city_code="0872",
        )

    async def estimate_transit(
        self,
        *,
        origin: tuple[float, float],
        destination: tuple[float, float],
    ) -> TransitEstimate:
        _ = (origin, destination)
        return TransitEstimate(summary="步行 12 分钟", duration_min=12, estimated=False)

    async def search_landmark_photos(
        self,
        *,
        city: str,
        landmark_hint: str | None = None,
    ) -> tuple[str | None, list[str]]:
        return (landmark_hint or f"{city}标志景区", [])
