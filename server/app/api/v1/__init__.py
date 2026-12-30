"""API v1 router aggregator."""

from __future__ import annotations

from fastapi import APIRouter

from app.api.v1 import asr, auth, events, health, intent, jobs, me, media, trips

v1_router = APIRouter(prefix="/v1")
v1_router.include_router(health.router)
v1_router.include_router(auth.router)
v1_router.include_router(intent.router)
v1_router.include_router(trips.router)
v1_router.include_router(jobs.router)
v1_router.include_router(asr.router)
v1_router.include_router(events.router)
v1_router.include_router(me.router)
v1_router.include_router(media.router)

__all__ = ["v1_router"]
