"""Health and readiness service."""

from __future__ import annotations

from fastapi import status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError, ErrorCode
from app.db.session import check_db_ready


class HealthService:
    """Checks database readiness without leaking DB imports into api/v1."""

    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def ensure_ready(self) -> None:
        """Raise 503 AppError if PostgreSQL is unreachable."""
        try:
            ok = await check_db_ready(self._session)
        except Exception as exc:
            raise AppError(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                code=ErrorCode.INTERNAL_ERROR,
                message="数据库连接暂不可用，请稍后重试",
            ) from exc

        if not ok:
            raise AppError(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                code=ErrorCode.INTERNAL_ERROR,
                message="数据库就绪检查未通过",
            )
