"""Health and readiness endpoints (/v1/healthz, /v1/readyz)."""

from __future__ import annotations

from typing import Annotated

from fastapi import APIRouter, Depends

from app.api.deps import get_health_service
from app.schemas.auth import HealthResponse
from app.services.health_service import HealthService

router = APIRouter(tags=["health"])


@router.get("/healthz", operation_id="healthz", summary="Liveness probe")
async def healthz() -> HealthResponse:
    """Return 200 OK when the ASGI process is alive."""
    return HealthResponse(status="ok")


@router.get("/readyz", operation_id="readyz", summary="Readiness probe (DB connectivity)")
async def readyz(
    health_service: Annotated[HealthService, Depends(get_health_service)],
) -> HealthResponse:
    """Verify PostgreSQL connectivity before serving traffic."""
    await health_service.ensure_ready()
    return HealthResponse(status="ok")
