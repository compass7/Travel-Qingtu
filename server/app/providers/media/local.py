"""Local filesystem + Pillow dual-size WebP cover store provider."""

from __future__ import annotations

import asyncio
import hashlib
import io
import json
import re
from pathlib import Path

import httpx
from PIL import Image, ImageOps, UnidentifiedImageError

from app.providers.media.base import CuratedMediaMatch, StoredMediaVariants

_SAFE_FILENAME_RE = re.compile(r"^[a-z0-9_-]{3,80}\.webp$")
_HERO_SIZE = (960, 360)
_THUMB_SIZE = (200, 200)
_MAX_IMAGE_BYTES = 8 * 1024 * 1024
_SERVER_DIR = Path(__file__).resolve().parents[3]


def _normalize_alias(raw: str) -> str:
    return re.sub(r"[\s·•/\-]+", "", raw).strip().lower()


def _crop_and_save_sync(
    raw_bytes: bytes,
    *,
    hero_path: Path,
    thumb_path: Path,
) -> bool:
    """Validate image quality and write 960x360 hero + 200x200 thumb WebP synchronously."""
    try:
        with Image.open(io.BytesIO(raw_bytes)) as img:
            rgb = img.convert("RGB")
            w, h = rgb.size
            if w < 400 or h < 240:
                return False
            ratio = w / h
            if ratio < 0.5 or ratio > 3.8:
                return False

            hero = ImageOps.fit(
                rgb,
                _HERO_SIZE,
                method=Image.Resampling.LANCZOS,
                centering=(0.5, 0.35),
            )
            thumb = ImageOps.fit(
                rgb,
                _THUMB_SIZE,
                method=Image.Resampling.LANCZOS,
                centering=(0.5, 0.5),
            )
    except (UnidentifiedImageError, OSError, ValueError):
        return False

    hero_path.parent.mkdir(parents=True, exist_ok=True)
    hero.save(hero_path, format="WEBP", quality=82, method=5)
    thumb.save(thumb_path, format="WEBP", quality=82, method=5)
    return True


class LocalMediaStoreProvider:
    """Serves curated covers and caches downloaded AMap landmark photos as dual-size WebP."""

    def __init__(
        self,
        *,
        http_client: httpx.AsyncClient,
        curated_dir: Path | None = None,
        cache_dir: Path | None = None,
    ) -> None:
        self._http = http_client
        self._curated_dir = (curated_dir or (_SERVER_DIR / "storage" / "curated_covers")).resolve()
        self._cache_dir = (cache_dir or (_SERVER_DIR / "storage" / "media_covers")).resolve()
        self._curated_entries: list[tuple[list[str], CuratedMediaMatch]] = []
        self._load_curated_manifest()

    def _load_curated_manifest(self) -> None:
        manifest_path = self._curated_dir / "manifest.json"
        if not manifest_path.exists():
            return
        try:
            payload = json.loads(manifest_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            return

        for item in payload.get("items", []):
            hero_file = str(item.get("hero_file") or "")
            thumb_file = str(item.get("thumb_file") or "")
            if not hero_file or not thumb_file:
                continue
            if not (self._curated_dir / hero_file).exists():
                continue
            if not (self._curated_dir / thumb_file).exists():
                continue
            aliases = [_normalize_alias(str(a)) for a in item.get("aliases", []) if str(a).strip()]
            match = CuratedMediaMatch(
                slug=str(item.get("slug") or ""),
                landmark_name=str(item.get("landmark_name") or ""),
                hero_url=f"/v1/media/covers/{hero_file}",
                thumb_url=f"/v1/media/covers/{thumb_file}",
            )
            self._curated_entries.append((aliases, match))

    def find_curated(self, query_key: str) -> CuratedMediaMatch | None:
        norm = _normalize_alias(query_key)
        if not norm:
            return None
        # Exact alias match first
        for aliases, match in self._curated_entries:
            if norm in aliases:
                return match
        # Fallback substring containment (e.g. "日本冲绳那霸" -> "冲绳")
        for aliases, match in self._curated_entries:
            if any(alias and (alias in norm or norm in alias) for alias in aliases):
                return match
        return None

    async def download_and_store_variants(
        self,
        *,
        cache_key: str,
        candidate_urls: list[str],
    ) -> StoredMediaVariants | None:
        digest = hashlib.sha256(cache_key.encode("utf-8")).hexdigest()[:12]
        hero_file = f"amap_{digest}_hero.webp"
        thumb_file = f"amap_{digest}_thumb.webp"
        hero_path = self._cache_dir / hero_file
        thumb_path = self._cache_dir / thumb_file

        for url in candidate_urls:
            if not url.startswith("http"):
                continue
            try:
                resp = await self._http.get(url, timeout=4.0, follow_redirects=True)
                if resp.status_code != 200:
                    continue
                if len(resp.content) > _MAX_IMAGE_BYTES or len(resp.content) < 1024:
                    continue
                ctype = resp.headers.get("content-type", "").lower()
                if "image" not in ctype and not url.lower().endswith(
                    (".jpg", ".jpeg", ".png", ".webp")
                ):
                    continue
            except httpx.HTTPError:
                continue

            ok = await asyncio.to_thread(
                _crop_and_save_sync,
                resp.content,
                hero_path=hero_path,
                thumb_path=thumb_path,
            )
            if ok:
                return StoredMediaVariants(
                    hero_url=f"/v1/media/covers/{hero_file}",
                    thumb_url=f"/v1/media/covers/{thumb_file}",
                    source_url=url,
                )
        return None

    def resolve_file_path(self, filename: str) -> Path | None:
        if not _SAFE_FILENAME_RE.fullmatch(filename):
            return None
        for directory in (self._curated_dir, self._cache_dir):
            candidate = (directory / filename).resolve()
            if candidate.parent == directory and candidate.is_file():
                return candidate
        return None
