"""FastAPI application factory with modern lifespan, middleware, and unified error handlers."""

from __future__ import annotations

import time
import uuid
from collections.abc import AsyncIterator, Awaitable, Callable
from contextlib import asynccontextmanager

import httpx
import sentry_sdk
import structlog
from fastapi import FastAPI, Request, Response
from fastapi.middleware.cors import CORSMiddleware
from slowapi import Limiter
from slowapi.util import get_remote_address

from app.api.v1 import v1_router
from app.core.config import Settings, get_settings
from app.core.errors import register_exception_handlers
from app.core.logging import configure_logging
from app.db.session import create_engine_from_settings, create_session_factory

logger = structlog.get_logger(__name__)


def create_app(settings: Settings | None = None) -> FastAPI:
    """Construct and wire the QingTu FastAPI application."""
    cfg = settings or get_settings()
    configure_logging(cfg.log_level)

    if cfg.sentry_dsn:
        sentry_sdk.init(dsn=cfg.sentry_dsn, environment=cfg.app_env, traces_sample_rate=0.1)

    @asynccontextmanager
    async def lifespan(application: FastAPI) -> AsyncIterator[None]:
        engine = create_engine_from_settings(cfg)
        application.state.engine = engine
        application.state.session_factory = create_session_factory(engine)
        application.state.http_client = httpx.AsyncClient(
            timeout=httpx.Timeout(30.0, connect=5.0),
            limits=httpx.Limits(max_connections=50, max_keepalive_connections=20),
        )
        logger.info("app_started", env=cfg.app_env)
        try:
            yield
        finally:
            await application.state.http_client.aclose()
            await engine.dispose()
            logger.info("app_stopped")

    application = FastAPI(
        title="QingTu (晴途) API",
        version="0.1.0",
        lifespan=lifespan,
    )
    application.state.limiter = Limiter(key_func=get_remote_address, default_limits=["120/minute"])

    application.add_middleware(
        CORSMiddleware,
        allow_origins=cfg.cors_origins,
        allow_origin_regex=r"^http://(localhost|127\.0\.0\.1)(:\d+)?$"
        if cfg.app_env == "local"
        else None,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    @application.middleware("http")
    async def request_context_middleware(
        request: Request,
        call_next: Callable[[Request], Awaitable[Response]],
    ) -> Response:
        request_id = request.headers.get("X-Request-ID") or str(uuid.uuid4())
        structlog.contextvars.clear_contextvars()
        structlog.contextvars.bind_contextvars(request_id=request_id)
        started = time.perf_counter()
        response = await call_next(request)
        latency_ms = int((time.perf_counter() - started) * 1000)
        response.headers["X-Request-ID"] = request_id
        response.headers["X-Content-Type-Options"] = "nosniff"
        response.headers["X-Frame-Options"] = "DENY"
        response.headers["Referrer-Policy"] = "no-referrer"
        logger.info(
            "http_request",
            method=request.method,
            path=request.url.path,
            status_code=response.status_code,
            latency_ms=latency_ms,
        )
        return response

    register_exception_handlers(application)
    application.include_router(v1_router)
    return application


app = create_app()
