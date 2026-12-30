"""Atomic PostgreSQL daily quota enforcement and summary service."""

from __future__ import annotations

from datetime import date, datetime, time, timedelta
from typing import Literal
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import status
from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings
from app.core.errors import AppError, ErrorCode
from app.db.models import UsageCounter
from app.schemas.me import QuotaItemResponse, QuotaSummaryResponse

QuotaKind = Literal["generate", "ai_edit", "intent", "asr"]

_SHANGHAI_TZ = ZoneInfo("Asia/Shanghai")

_QUOTA_DISPLAY_ORDER: tuple[tuple[QuotaKind, str], ...] = (
    ("generate", "AI 行程生成"),
    ("ai_edit", "AI 追问局部微调"),
    ("asr", "实时语音识别（≤60秒）"),
    ("intent", "AI 意图解析"),
)


def current_business_day() -> date:
    """Return current business natural day in Asia/Shanghai timezone."""
    return datetime.now(tz=_SHANGHAI_TZ).date()


def next_reset_timestamp(business_day: date) -> datetime:
    """Return midnight Asia/Shanghai timestamp when the given business day's quota resets."""
    return datetime.combine(business_day + timedelta(days=1), time.min, tzinfo=_SHANGHAI_TZ)


class QuotaService:
    """Enforces per-user daily limits via single-statement PostgreSQL Upsert."""

    def __init__(self, session: AsyncSession, settings: Settings) -> None:
        self._session = session
        self._settings = settings

    def limit_for(self, kind: QuotaKind) -> int:
        """Resolve configured daily limit for a quota kind."""
        mapping: dict[QuotaKind, int] = {
            "generate": self._settings.quota_generate_daily,
            "ai_edit": self._settings.quota_ai_edit_daily,
            "intent": self._settings.quota_intent_daily,
            "asr": self._settings.quota_asr_daily,
        }
        return mapping[kind]

    async def consume(self, *, user_id: UUID, kind: QuotaKind) -> int:
        """Atomically increment daily usage if under limit; raise 429 QUOTA_EXCEEDED otherwise."""
        daily_limit = self.limit_for(kind)
        today = current_business_day()

        stmt = (
            pg_insert(UsageCounter)
            .values(user_id=user_id, day=today, kind=kind, count=1)
            .on_conflict_do_update(
                index_elements=[UsageCounter.user_id, UsageCounter.day, UsageCounter.kind],
                set_={"count": UsageCounter.count + 1},
                where=UsageCounter.count < daily_limit,
            )
            .returning(UsageCounter.count)
        )
        result = await self._session.execute(stmt)
        new_count = result.scalar_one_or_none()
        if new_count is None:
            raise AppError(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                code=ErrorCode.QUOTA_EXCEEDED,
                message="今日额度已用完，请明日再来",
            )
        await self._session.commit()
        return int(new_count)

    async def get_daily_summary(self, *, user_id: UUID) -> QuotaSummaryResponse:
        """Return real-time daily quota usage and remaining balance for the user."""
        today = current_business_day()
        rows = (
            await self._session.execute(
                select(UsageCounter.kind, UsageCounter.count).where(
                    UsageCounter.user_id == user_id,
                    UsageCounter.day == today,
                )
            )
        ).all()
        used_by_kind: dict[str, int] = {str(kind): int(count) for kind, count in rows}

        items: list[QuotaItemResponse] = []
        for kind, label in _QUOTA_DISPLAY_ORDER:
            limit = self.limit_for(kind)
            used = used_by_kind.get(kind, 0)
            items.append(
                QuotaItemResponse(
                    kind=kind,
                    label=label,
                    used=used,
                    limit=limit,
                    remaining=max(0, limit - used),
                )
            )

        return QuotaSummaryResponse(
            day=today,
            reset_at=next_reset_timestamp(today),
            items=items,
        )
