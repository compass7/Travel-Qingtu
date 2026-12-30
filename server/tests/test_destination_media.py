"""Tests for destination cover media provider, dual-size Pillow crop, and /v1/media endpoints."""

from __future__ import annotations

import io
from pathlib import Path
from uuid import uuid4

import httpx
import pytest
from fastapi import status
from PIL import Image

from app.api.deps import get_current_user_id, get_media_service
from app.core.errors import AppError, ErrorCode
from app.main import create_app
from app.providers.media.local import LocalMediaStoreProvider, _crop_and_save_sync
from app.schemas.media import DestinationMediaResponse
from app.services.media_service import infer_is_domestic, normalize_destination_key


def _make_sample_jpeg(width: int, height: int) -> bytes:
    buf = io.BytesIO()
    img = Image.new("RGB", (width, height), color=(56, 163, 241))
    img.save(buf, format="JPEG", quality=90)
    return buf.getvalue()


def test_destination_key_normalization_and_domestic_detection() -> None:
    assert normalize_destination_key("云南 · 大理") == "大理"
    assert normalize_destination_key("日本 · 冲绳") == "冲绳"
    assert normalize_destination_key("杭州") == "杭州"
    assert infer_is_domestic("云南 · 大理") is True
    assert infer_is_domestic("日本 · 冲绳") is False
    assert infer_is_domestic("瑞士") is False


def test_pillow_dual_size_crop_and_path_traversal_guard(tmp_path: Path) -> None:
    hero_path = tmp_path / "amap_demo_hero.webp"
    thumb_path = tmp_path / "amap_demo_thumb.webp"

    # Qualifying 1200x800 photo succeeds and yields exact 960x360 and 200x200 WebP
    ok = _crop_and_save_sync(
        _make_sample_jpeg(1200, 800),
        hero_path=hero_path,
        thumb_path=thumb_path,
    )
    assert ok is True
    with Image.open(hero_path) as hero_img:
        assert hero_img.size == (960, 360)
        assert hero_img.format == "WEBP"
    with Image.open(thumb_path) as thumb_img:
        assert thumb_img.size == (200, 200)
        assert thumb_img.format == "WEBP"

    # Too-small 200x150 photo is rejected
    small_ok = _crop_and_save_sync(
        _make_sample_jpeg(200, 150),
        hero_path=tmp_path / "bad_hero.webp",
        thumb_path=tmp_path / "bad_thumb.webp",
    )
    assert small_ok is False

    # Path traversal protection on LocalMediaStoreProvider
    store = LocalMediaStoreProvider(
        http_client=httpx.AsyncClient(),
        curated_dir=tmp_path,
        cache_dir=tmp_path,
    )
    assert store.resolve_file_path("amap_demo_hero.webp") == hero_path.resolve()
    assert store.resolve_file_path("../secret.webp") is None
    assert store.resolve_file_path("amap_demo_hero.png") is None


def test_local_media_store_loads_curated_manifest_for_20_cities() -> None:
    store = LocalMediaStoreProvider(http_client=httpx.AsyncClient())
    okinawa = store.find_curated("日本 · 冲绳")
    assert okinawa is not None
    assert okinawa.hero_url == "/v1/media/covers/curated_okinawa_hero.webp"
    assert okinawa.thumb_url == "/v1/media/covers/curated_okinawa_thumb.webp"

    dali = store.find_curated("云南 · 大理")
    assert dali is not None
    assert store.resolve_file_path("curated_dali_hero.webp") is not None
    assert store.resolve_file_path("curated_dali_thumb.webp") is not None


class _FakeMediaService:
    def __init__(self, sample_file: Path) -> None:
        self._sample_file = sample_file

    async def resolve_destination_cover(
        self,
        *,
        destination: str,
        landmark_hint: str | None = None,
    ) -> DestinationMediaResponse:
        _ = landmark_hint
        key = normalize_destination_key(destination)
        return DestinationMediaResponse(
            query_key=key,
            cover_image_url="/v1/media/covers/curated_okinawa_hero.webp",
            thumb_image_url="/v1/media/covers/curated_okinawa_thumb.webp",
            landmark_name="古宇利跨海大桥",
            source="curated",
        )

    def resolve_cover_file(self, filename: str) -> Path:
        if filename == "curated_okinawa_hero.webp":
            return self._sample_file
        raise AppError(
            status_code=status.HTTP_404_NOT_FOUND,
            code=ErrorCode.NOT_FOUND,
            message="封面图片不存在",
        )


@pytest.mark.asyncio
async def test_media_endpoints_destination_and_cover_file(tmp_path: Path) -> None:
    sample_webp = tmp_path / "curated_okinawa_hero.webp"
    _crop_and_save_sync(
        _make_sample_jpeg(1000, 600),
        hero_path=sample_webp,
        thumb_path=tmp_path / "curated_okinawa_thumb.webp",
    )

    app = create_app()
    app.dependency_overrides[get_current_user_id] = lambda: uuid4()
    app.dependency_overrides[get_media_service] = lambda: _FakeMediaService(sample_webp)

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        r_meta = await client.get("/v1/media/destination", params={"q": "日本 · 冲绳"})
        assert r_meta.status_code == status.HTTP_200_OK
        body = r_meta.json()
        assert body["source"] == "curated"
        assert body["cover_image_url"] == "/v1/media/covers/curated_okinawa_hero.webp"
        assert body["thumb_image_url"] == "/v1/media/covers/curated_okinawa_thumb.webp"

        r_file = await client.get("/v1/media/covers/curated_okinawa_hero.webp")
        assert r_file.status_code == status.HTTP_200_OK
        assert r_file.headers["content-type"] == "image/webp"
        assert r_file.headers["access-control-allow-origin"] == "*"
        assert "max-age=2592000" in r_file.headers["cache-control"]

        r_missing = await client.get("/v1/media/covers/nonexistent.webp")
        assert r_missing.status_code == status.HTTP_404_NOT_FOUND
        assert r_missing.json()["error"]["code"] == ErrorCode.NOT_FOUND
