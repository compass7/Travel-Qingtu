"""Abstract protocol and value objects for destination cover media storage."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Protocol, runtime_checkable


@dataclass(frozen=True, slots=True)
class CuratedMediaMatch:
    """Resolved curated popular-city dual-size WebP cover."""

    slug: str
    landmark_name: str
    hero_url: str
    thumb_url: str


@dataclass(frozen=True, slots=True)
class StoredMediaVariants:
    """Downloaded and dual-cropped self-hosted WebP cover pair."""

    hero_url: str
    thumb_url: str
    source_url: str


@runtime_checkable
class MediaStoreProvider(Protocol):
    """Protocol for curated cover lookup, Pillow dual-size cropping, and local file resolution."""

    def find_curated(self, query_key: str) -> CuratedMediaMatch | None:
        """Look up a curated destination cover by normalized city/destination key."""
        ...

    async def download_and_store_variants(
        self,
        *,
        cache_key: str,
        candidate_urls: list[str],
    ) -> StoredMediaVariants | None:
        """Download first qualifying candidate photo, crop 960x360 + 200x200 WebP, and store."""
        ...

    def resolve_file_path(self, filename: str) -> Path | None:
        """Safely resolve a stored cover filename to an existing local Path."""
        ...
