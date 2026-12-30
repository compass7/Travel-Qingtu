"""Unified QingTu error envelope and FastAPI exception handlers."""

from __future__ import annotations

from enum import StrEnum

from fastapi import FastAPI, HTTPException, Request, status
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict
from slowapi.errors import RateLimitExceeded


class ErrorCode(StrEnum):
    """Standard QingTu API error codes aligned with contracts/openapi.json."""

    QUOTA_EXCEEDED = "QUOTA_EXCEEDED"
    INTENT_INCOMPLETE = "INTENT_INCOMPLETE"
    VERSION_CONFLICT = "VERSION_CONFLICT"
    LLM_TIMEOUT = "LLM_TIMEOUT"
    LLM_INVALID_OUTPUT = "LLM_INVALID_OUTPUT"
    ASR_UNAVAILABLE = "ASR_UNAVAILABLE"
    CONTENT_BLOCKED = "CONTENT_BLOCKED"
    UNAUTHORIZED = "UNAUTHORIZED"
    NOT_FOUND = "NOT_FOUND"
    VALIDATION_ERROR = "VALIDATION_ERROR"
    INTERNAL_ERROR = "INTERNAL_ERROR"


class ErrorDetail(BaseModel):
    """Inner error detail object."""

    model_config = ConfigDict(extra="forbid")

    code: ErrorCode
    message: str


class ErrorEnvelope(BaseModel):
    """Top-level unified error response envelope."""

    model_config = ConfigDict(extra="forbid")

    error: ErrorDetail


class AppError(Exception):
    """Domain exception mapped to unified HTTP ErrorEnvelope."""

    def __init__(
        self,
        *,
        status_code: int,
        code: ErrorCode,
        message: str,
    ) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.code = code
        self.message = message


def _envelope_response(status_code: int, code: ErrorCode, message: str) -> JSONResponse:
    payload = ErrorEnvelope(error=ErrorDetail(code=code, message=message))
    return JSONResponse(status_code=status_code, content=payload.model_dump(mode="json"))


def register_exception_handlers(app: FastAPI) -> None:
    """Attach unified exception handlers to FastAPI application."""

    @app.exception_handler(AppError)
    async def handle_app_error(_request: Request, exc: AppError) -> JSONResponse:
        return _envelope_response(exc.status_code, exc.code, exc.message)

    @app.exception_handler(RequestValidationError)
    async def handle_validation_error(
        _request: Request, exc: RequestValidationError
    ) -> JSONResponse:
        first_err = exc.errors()[0] if exc.errors() else None
        detail = str(first_err.get("msg", "请求参数校验失败")) if first_err else "请求参数校验失败"
        return _envelope_response(
            status.HTTP_422_UNPROCESSABLE_ENTITY,
            ErrorCode.VALIDATION_ERROR,
            f"参数校验失败：{detail}",
        )

    @app.exception_handler(HTTPException)
    async def handle_http_exception(_request: Request, exc: HTTPException) -> JSONResponse:
        code_map = {
            status.HTTP_401_UNAUTHORIZED: ErrorCode.UNAUTHORIZED,
            status.HTTP_404_NOT_FOUND: ErrorCode.NOT_FOUND,
            status.HTTP_409_CONFLICT: ErrorCode.VERSION_CONFLICT,
            status.HTTP_429_TOO_MANY_REQUESTS: ErrorCode.QUOTA_EXCEEDED,
        }
        code = code_map.get(exc.status_code, ErrorCode.INTERNAL_ERROR)
        message = exc.detail if isinstance(exc.detail, str) else "请求处理失败"
        return _envelope_response(exc.status_code, code, message)

    @app.exception_handler(RateLimitExceeded)
    async def handle_rate_limit(_request: Request, _exc: RateLimitExceeded) -> JSONResponse:
        return _envelope_response(
            status.HTTP_429_TOO_MANY_REQUESTS,
            ErrorCode.QUOTA_EXCEEDED,
            "请求过于频繁，请稍后再试",
        )

    @app.exception_handler(Exception)
    async def handle_unexpected_error(_request: Request, _exc: Exception) -> JSONResponse:
        return _envelope_response(
            status.HTTP_500_INTERNAL_SERVER_ERROR,
            ErrorCode.INTERNAL_ERROR,
            "服务开小差了，请稍后重试",
        )
