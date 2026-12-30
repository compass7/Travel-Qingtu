"""Abstract Maps / POI provider protocol."""

from __future__ import annotations

from typing import Protocol, runtime_checkable

from app.domain.models import PoiResult, TransitEstimate


@runtime_checkable
class MapsProvider(Protocol):
    """Protocol implemented by AMap Web Service and Fake maps providers."""

    async def search_poi(self, *, city: str, query: str) -> PoiResult:
        """Search a POI within city and return normalized coordinates/metadata."""
        ...

    async def estimate_transit(
        self,
        *,
        origin: tuple[float, float],
        destination: tuple[float, float],
    ) -> TransitEstimate:
        """Estimate travel mode and duration between two (lat, lng) points."""
        ...

    async def search_landmark_photos(
        self,
        *,
        city: str,
        landmark_hint: str | None = None,
    ) -> tuple[str | None, list[str]]:
        """Search representative scenic landmark photos for a domestic city."""
        ...
