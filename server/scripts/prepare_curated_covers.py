"""Prepare curated dual-size WebP destination covers (960x360 hero + 200x200 thumb).

- Crops local/generated overseas raw photos from the given directory into WebP variants.
- Fetches domestic top-city landmark photos using the configured AMAP_WEB_KEY (when present).
- Writes `server/storage/curated_covers/manifest.json`.
"""

from __future__ import annotations

import argparse
import io
import json
import sys
from pathlib import Path
from typing import Any

import httpx
from PIL import Image, ImageOps

SERVER_DIR = Path(__file__).resolve().parents[1]
if str(SERVER_DIR) not in sys.path:
    sys.path.insert(0, str(SERVER_DIR))

from app.core.config import get_settings  # noqa: E402

CURATED_DIR = SERVER_DIR / "storage" / "curated_covers"
HERO_SIZE = (960, 360)
THUMB_SIZE = (200, 200)
BAD_POI_KEYWORDS = ("售票", "停车场", "游客中心", "卫生间", "厕所", "公交", "地铁", "出口", "入口")

OVERSEAS_SPECS: list[dict[str, Any]] = [
    {
        "slug": "okinawa",
        "prefix": "okinawa_raw",
        "landmark": "古宇利跨海大桥",
        "aliases": ["冲绳", "日本·冲绳", "那霸", "okinawa"],
    },
    {
        "slug": "kyoto",
        "prefix": "kyoto_raw",
        "landmark": "东山八坂塔",
        "aliases": ["京都", "日本·京都", "kyoto"],
    },
    {
        "slug": "tokyo",
        "prefix": "tokyo_raw",
        "landmark": "东京塔与富士山",
        "aliases": ["东京", "日本·东京", "tokyo"],
    },
    {
        "slug": "osaka",
        "prefix": "osaka_raw",
        "landmark": "大阪城天守阁",
        "aliases": ["大阪", "日本·大阪", "osaka"],
    },
    {
        "slug": "iceland",
        "prefix": "iceland_raw",
        "landmark": "教会山与瀑布",
        "aliases": ["冰岛", "雷克雅未克", "iceland"],
    },
    {
        "slug": "switzerland",
        "prefix": "switzerland_raw",
        "landmark": "因特拉肯与少女峰",
        "aliases": ["瑞士", "因特拉肯", "少女峰", "苏黎世", "switzerland"],
    },
]

DOMESTIC_SPECS: list[dict[str, Any]] = [
    {"slug": "dali", "city": "大理", "query": "洱海", "aliases": ["大理", "云南·大理", "洱海"]},
    {"slug": "chengdu", "city": "成都", "query": "宽窄巷子", "aliases": ["成都", "四川·成都"]},
    {
        "slug": "hangzhou",
        "city": "杭州",
        "query": "西湖风景名胜区",
        "aliases": ["杭州", "浙江·杭州", "西湖"],
    },
    {"slug": "beijing", "city": "北京", "query": "故宫博物院", "aliases": ["北京", "中国·北京"]},
    {"slug": "shanghai", "city": "上海", "query": "外滩", "aliases": ["上海", "中国·上海"]},
    {"slug": "xian", "city": "西安", "query": "大雁塔", "aliases": ["西安", "陕西·西安"]},
    {"slug": "chongqing", "city": "重庆", "query": "洪崖洞", "aliases": ["重庆", "中国·重庆"]},
    {
        "slug": "xiamen",
        "city": "厦门",
        "query": "鼓浪屿",
        "aliases": ["厦门", "福建·厦门", "鼓浪屿"],
    },
    {"slug": "sanya", "city": "三亚", "query": "亚龙湾", "aliases": ["三亚", "海南·三亚"]},
    {
        "slug": "altay",
        "city": "阿勒泰",
        "query": "喀纳斯景区",
        "aliases": ["阿勒泰", "新疆·阿勒泰", "喀纳斯", "禾木"],
    },
    {"slug": "lijiang", "city": "丽江", "query": "丽江古城", "aliases": ["丽江", "云南·丽江"]},
    {"slug": "quanzhou", "city": "泉州", "query": "开元寺", "aliases": ["泉州", "福建·泉州"]},
    {
        "slug": "guilin",
        "city": "桂林",
        "query": "漓江风景名胜区",
        "aliases": ["桂林", "广西·桂林", "阳朔"],
    },
    {"slug": "qingdao", "city": "青岛", "query": "栈桥", "aliases": ["青岛", "山东·青岛"]},
]


def save_dual_webp(raw_bytes: bytes, slug: str) -> tuple[str, str]:
    """Validate resolution and emit curated_{slug}_hero.webp + curated_{slug}_thumb.webp."""
    with Image.open(io.BytesIO(raw_bytes)) as img:
        rgb = img.convert("RGB")
        w, h = rgb.size
        if w < 400 or h < 240:
            msg = f"Image too small ({w}x{h})"
            raise ValueError(msg)
        ratio = w / h
        if ratio < 0.5 or ratio > 3.8:
            msg = f"Extreme aspect ratio ({ratio:.2f})"
            raise ValueError(msg)

        hero = ImageOps.fit(
            rgb,
            HERO_SIZE,
            method=Image.Resampling.LANCZOS,
            centering=(0.5, 0.35),
        )
        thumb = ImageOps.fit(
            rgb,
            THUMB_SIZE,
            method=Image.Resampling.LANCZOS,
            centering=(0.5, 0.5),
        )

    hero_file = f"curated_{slug}_hero.webp"
    thumb_file = f"curated_{slug}_thumb.webp"
    hero.save(CURATED_DIR / hero_file, format="WEBP", quality=84, method=6)
    thumb.save(CURATED_DIR / thumb_file, format="WEBP", quality=84, method=6)
    return hero_file, thumb_file


def fetch_domestic_from_amap(
    client: httpx.Client,
    api_key: str,
    city: str,
    query: str,
) -> tuple[str, bytes] | None:
    """Fetch first quality landmark image for a domestic city via AMap v3 place search."""
    for kw in (query, f"{city} 风景名胜"):
        try:
            resp = client.get(
                "https://restapi.amap.com/v3/place/text",
                params={
                    "key": api_key,
                    "keywords": kw,
                    "city": city,
                    "citylimit": "true",
                    "types": "110000",
                    "offset": 5,
                    "page": 1,
                    "extensions": "all",
                },
                timeout=8.0,
            )
            resp.raise_for_status()
            data = resp.json()
        except Exception as exc:
            print(f"  [warn] AMap query failed for {city}/{kw}: {exc}")
            continue

        if data.get("status") != "1":
            continue

        for poi in data.get("pois") or []:
            name = str(poi.get("name") or "")
            if any(bad in name for bad in BAD_POI_KEYWORDS):
                continue
            for photo in poi.get("photos") or []:
                url = str(photo.get("url") or "").strip()
                if not url.startswith("http"):
                    continue
                try:
                    img_resp = client.get(url, timeout=8.0, follow_redirects=True)
                    img_resp.raise_for_status()
                    ctype = img_resp.headers.get("content-type", "").lower()
                    if "image" not in ctype and not url.lower().endswith(
                        (".jpg", ".jpeg", ".png", ".webp")
                    ):
                        continue
                    with Image.open(io.BytesIO(img_resp.content)) as probe:
                        pw, ph = probe.size
                    if pw >= 400 and ph >= 240 and 0.6 <= (pw / ph) <= 3.5:
                        return name or query, img_resp.content
                except Exception as exc:
                    print(f"  [warn] skip candidate photo for {city}: {exc}")
                    continue
    return None


def main() -> None:
    parser = argparse.ArgumentParser(description="Build curated destination cover library.")
    parser.add_argument(
        "--raw-dir",
        type=Path,
        default=None,
        help="Directory containing generated overseas raw images (*_raw_*.jpg).",
    )
    args = parser.parse_args()

    CURATED_DIR.mkdir(parents=True, exist_ok=True)
    manifest_path = CURATED_DIR / "manifest.json"
    existing: dict[str, dict[str, Any]] = {}
    if manifest_path.exists():
        raw_manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        for entry in raw_manifest.get("items", []):
            existing[str(entry["slug"])] = entry

    entries: dict[str, dict[str, Any]] = dict(existing)

    # 1. Process overseas curated images from --raw-dir
    if args.raw_dir and args.raw_dir.exists():
        for spec in OVERSEAS_SPECS:
            matches = sorted(args.raw_dir.glob(f"{spec['prefix']}*"))
            if not matches:
                print(f"[skip] overseas {spec['slug']}: no file matching {spec['prefix']}*")
                continue
            raw_bytes = matches[-1].read_bytes()
            hero_file, thumb_file = save_dual_webp(raw_bytes, str(spec["slug"]))
            entries[str(spec["slug"])] = {
                "slug": spec["slug"],
                "landmark_name": spec["landmark"],
                "aliases": spec["aliases"],
                "hero_file": hero_file,
                "thumb_file": thumb_file,
                "source": "curated",
            }
            print(f"[ok] overseas {spec['slug']} -> {hero_file}, {thumb_file}")

    # 2. Fetch domestic curated cities via existing AMAP_WEB_KEY
    settings = get_settings()
    if settings.amap_web_key:
        with httpx.Client(headers={"User-Agent": "QingTu-MediaPrep/1.0"}) as client:
            for spec in DOMESTIC_SPECS:
                slug = str(spec["slug"])
                hero_path = CURATED_DIR / f"curated_{slug}_hero.webp"
                thumb_path = CURATED_DIR / f"curated_{slug}_thumb.webp"
                if hero_path.exists() and thumb_path.exists() and slug in entries:
                    print(f"[cached] domestic {slug}")
                    continue
                fetched = fetch_domestic_from_amap(
                    client,
                    settings.amap_web_key,
                    str(spec["city"]),
                    str(spec["query"]),
                )
                if fetched is None:
                    print(f"[warn] domestic {slug}: no qualifying AMap photo found")
                    continue
                landmark, raw_bytes = fetched
                hero_file, thumb_file = save_dual_webp(raw_bytes, slug)
                entries[slug] = {
                    "slug": slug,
                    "landmark_name": landmark,
                    "aliases": spec["aliases"],
                    "hero_file": hero_file,
                    "thumb_file": thumb_file,
                    "source": "curated",
                }
                print(f"[ok] domestic {slug} ({landmark}) -> {hero_file}, {thumb_file}")
    else:
        print("[info] AMAP_WEB_KEY not configured; skipping domestic AMap fetch")

    ordered = [entries[k] for k in sorted(entries.keys())]
    manifest_path.write_text(
        json.dumps({"items": ordered}, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"Wrote {len(ordered)} curated destination entries to {manifest_path}")


if __name__ == "__main__":
    main()
