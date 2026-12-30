"""Deterministic offline FakeMediaStoreProvider for tests."""

from __future__ import annotations

from pathlib import Path

from app.providers.media.base import CuratedMediaMatch, StoredMediaVariants


class FakeMediaStoreProvider:
    """Offline deterministic media store without disk or network I/O."""

    def __init__(self, *, curated_map: dict[str, CuratedMediaMatch] | None = None) -> None:
        self._curated = curated_map or {
            "冲绳": CuratedMediaMatch(
                slug="okinawa",
                landmark_name="古宇利跨海大桥",
                hero_url="/v1/media/covers/curated_okinawa_hero.webp",
                thumb_url="/v1/media/covers/curated_okinawa_thumb.webp",
            ),
            "大理": CuratedMediaMatch(
                slug="dali",
                landmark_name="洱海生态廊道",
                hero_url="/v1/media/covers/curated_dali_hero.webp",
                thumb_url="/v1/media/covers/curated_dali_thumb.webp",
            ),
        }

    def find_curated(self, query_key: str) -> CuratedMediaMatch | None:
        for key, match in self._curated.items():
            if key in query_key or query_key in key:
                return match
        return None

    async def download_and_store_variants(
        self,
        *,
        cache_key: str,
        candidate_urls: list[str],
    ) -> StoredMediaVariants | None:
        if not candidate_urls:
            return None
        safe_slug = abs(hash(cache_key)) % 100000
        return StoredMediaVariants(
            hero_url=f"/v1/media/covers/amap_{safe_slug}_hero.webp",
            thumb_url=f"/v1/media/covers/amap_{safe_slug}_thumb.webp",
            source_url=candidate_urls[0],
        )

    def resolve_file_path(self, filename: str) -> Path | None:
        _ = filename
        return None
