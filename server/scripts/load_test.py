"""20-concurrency load test for QingTu backend (TECH_SPEC.md Section 12).

Usage:
    python scripts/load_test.py --base-url http://127.0.0.1:8000 --concurrency 20
"""

from __future__ import annotations

import argparse
import asyncio
import statistics
import time
import uuid

import httpx


async def _run_single_user(client: httpx.AsyncClient, idx: int) -> tuple[bool, float]:
    started = time.perf_counter()
    try:
        auth_resp = await client.post(
            "/v1/auth/device",
            json={"device_id": f"loadtest-device-{idx:04d}-{uuid.uuid4().hex[:8]}"},
        )
        auth_resp.raise_for_status()
        token = auth_resp.json()["access_token"]

        gen_resp = await client.post(
            "/v1/trips/generate",
            headers={
                "Authorization": f"Bearer {token}",
                "Idempotency-Key": f"load-{uuid.uuid4().hex}",
            },
            json={
                "destination": "云南 · 大理",
                "days_count": 3,
                "companions": "情侣双人",
                "rhythm": "松弛慢游",
                "budget": 4500,
                "styles": ["自然风光", "咖啡逛店"],
                "constraints": ["不想早起"],
                "input_source": "text",
                "raw_input": "想去大理玩 3 天，预算 4500",
            },
        )
        ok = gen_resp.status_code == 202
    except Exception:
        ok = False
    elapsed_ms = (time.perf_counter() - started) * 1000
    return ok, elapsed_ms


async def main() -> int:
    parser = argparse.ArgumentParser(description="QingTu 20-concurrency load test")
    parser.add_argument("--base-url", default="http://127.0.0.1:8000")
    parser.add_argument("--concurrency", type=int, default=20)
    args = parser.parse_args()

    async with httpx.AsyncClient(base_url=args.base_url, timeout=30.0) as client:
        results = await asyncio.gather(
            *[_run_single_user(client, i) for i in range(args.concurrency)]
        )

    latencies = sorted(ms for _, ms in results)
    ok_count = sum(1 for ok, _ in results if ok)
    p50 = statistics.median(latencies)
    p90 = latencies[min(len(latencies) - 1, int(len(latencies) * 0.9))]
    p99 = latencies[min(len(latencies) - 1, int(len(latencies) * 0.99))]

    print(
        f"Concurrency={args.concurrency} | Success={ok_count}/{args.concurrency} "
        f"| P50={p50:.1f}ms | P90={p90:.1f}ms | P99={p99:.1f}ms"
    )
    return 0 if ok_count == args.concurrency else 1


if __name__ == "__main__":
    raise SystemExit(asyncio.run(main()))
