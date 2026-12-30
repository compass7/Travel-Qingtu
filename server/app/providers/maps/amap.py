"""AMap (高德) Web Service API provider with tenacity retries (server-side only)."""

from __future__ import annotations

import httpx
from tenacity import retry, retry_if_exception_type, stop_after_attempt, wait_exponential

from app.domain.models import PoiResult, TransitEstimate

AMAP_BASE_URL = "https://restapi.amap.com/v3"


class RetryableMapsError(Exception):
    """Transient AMap HTTP 5xx/timeout error."""


class AmapMapsProvider:
    """Calls AMap v3 place search and walking/driving direction APIs."""

    def __init__(self, *, api_key: str, http_client: httpx.AsyncClient) -> None:
        self._api_key = api_key
        self._http = http_client

    @retry(
        retry=retry_if_exception_type((RetryableMapsError, httpx.TimeoutException)),
        wait=wait_exponential(multiplier=0.3, min=0.3, max=2.0),
        stop=stop_after_attempt(3),
        reraise=True,
    )
    async def search_poi(self, *, city: str, query: str) -> PoiResult:
        """Search POI by city and keyword via AMap /v3/place/text."""
        resp = await self._http.get(
            f"{AMAP_BASE_URL}/place/text",
            params={
                "key": self._api_key,
                "keywords": query,
                "city": city,
                "citylimit": "true",
                "offset": 1,
                "page": 1,
                "extensions": "base",
            },
            timeout=6.0,
        )
        if resp.status_code >= 500:
            raise RetryableMapsError(f"AMap HTTP {resp.status_code}")
        resp.raise_for_status()

        data = resp.json()
        pois = data.get("pois") or []
        if data.get("status") != "1" or not pois:
            return PoiResult(found=False)

        top = pois[0]
        loc = str(top.get("location", ""))
        lat: float | None = None
        lng: float | None = None
        if "," in loc:
            lng_str, lat_str = loc.split(",", 1)
            try:
                lng = float(lng_str)
                lat = float(lat_str)
            except ValueError:
                lat, lng = None, None

        return PoiResult(
            found=True,
            poi_id=str(top.get("id")) if top.get("id") else None,
            name=str(top.get("name")) if top.get("name") else query,
            address=str(top.get("address")) if isinstance(top.get("address"), str) else None,
            lat=lat,
            lng=lng,
            city_code=str(top.get("citycode")) if top.get("citycode") else None,
        )

    @retry(
        retry=retry_if_exception_type((RetryableMapsError, httpx.TimeoutException)),
        wait=wait_exponential(multiplier=0.3, min=0.3, max=2.0),
        stop=stop_after_attempt(2),
        reraise=True,
    )
    async def estimate_transit(
        self,
        *,
        origin: tuple[float, float],
        destination: tuple[float, float],
    ) -> TransitEstimate:
        """Query AMap walking direction first; switch to driving if > 1.8km."""
        origin_param = f"{origin[1]:.6f},{origin[0]:.6f}"
        dest_param = f"{destination[1]:.6f},{destination[0]:.6f}"

        resp = await self._http.get(
            f"{AMAP_BASE_URL}/direction/walking",
            params={
                "key": self._api_key,
                "origin": origin_param,
                "destination": dest_param,
            },
            timeout=6.0,
        )
        if resp.status_code >= 500:
            raise RetryableMapsError(f"AMap walking HTTP {resp.status_code}")
        resp.raise_for_status()
        data = resp.json()
        paths = (data.get("route") or {}).get("paths") or []
        if data.get("status") == "1" and paths:
            dist_m = int(paths[0].get("distance", 0))
            dur_s = int(paths[0].get("duration", 0))
            if dist_m <= 1800 and dur_s > 0:
                mins = max(1, round(dur_s / 60))
                return TransitEstimate(
                    summary=f"步行 {mins} 分钟", duration_min=mins, estimated=False
                )

        drive_resp = await self._http.get(
            f"{AMAP_BASE_URL}/direction/driving",
            params={
                "key": self._api_key,
                "origin": origin_param,
                "destination": dest_param,
                "strategy": 0,
            },
            timeout=6.0,
        )
        if drive_resp.status_code >= 500:
            raise RetryableMapsError(f"AMap driving HTTP {drive_resp.status_code}")
        drive_resp.raise_for_status()
        drive_data = drive_resp.json()
        drive_paths = (drive_data.get("route") or {}).get("paths") or []
        if drive_data.get("status") == "1" and drive_paths:
            dur_s = int(drive_paths[0].get("duration", 0))
            mins = max(1, round(dur_s / 60))
            return TransitEstimate(summary=f"驾车 {mins} 分钟", duration_min=mins, estimated=False)

        raise RetryableMapsError("AMap returned empty route paths")

    @retry(
        retry=retry_if_exception_type((RetryableMapsError, httpx.TimeoutException)),
        wait=wait_exponential(multiplier=0.3, min=0.3, max=1.5),
        stop=stop_after_attempt(2),
        reraise=True,
    )
    async def search_landmark_photos(
        self,
        *,
        city: str,
        landmark_hint: str | None = None,
    ) -> tuple[str | None, list[str]]:
        """Search scenic POI photos for a domestic destination via AMap extensions=all."""
        bad_keywords = ("售票", "停车场", "游客中心", "卫生间", "厕所", "公交", "地铁")
        queries = [q for q in (landmark_hint, f"{city} 风景名胜", city) if q and q.strip()]
        seen_urls: set[str] = set()
        candidates: list[str] = []
        matched_landmark: str | None = None

        for kw in queries:
            resp = await self._http.get(
                f"{AMAP_BASE_URL}/place/text",
                params={
                    "key": self._api_key,
                    "keywords": kw.strip(),
                    "city": city,
                    "citylimit": "true",
                    "types": "110000",
                    "offset": 5,
                    "page": 1,
                    "extensions": "all",
                },
                timeout=3.5,
            )
            if resp.status_code >= 500:
                raise RetryableMapsError(f"AMap landmark photo HTTP {resp.status_code}")
            resp.raise_for_status()
            data = resp.json()
            if data.get("status") != "1":
                continue

            for poi in data.get("pois") or []:
                name = str(poi.get("name") or "").strip()
                if not name or any(bad in name for bad in bad_keywords):
                    continue
                for photo in poi.get("photos") or []:
                    url = str(photo.get("url") or "").strip()
                    if url.startswith("http") and url not in seen_urls:
                        seen_urls.add(url)
                        candidates.append(url)
                        if matched_landmark is None:
                            matched_landmark = name
                        if len(candidates) >= 5:
                            return matched_landmark, candidates
            if candidates:
                break

        return matched_landmark, candidates
