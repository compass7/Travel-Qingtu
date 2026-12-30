"""Batch analytics event ingestion service with sensitive key scrubbing."""

from __future__ import annotations

from typing import Any
from uuid import UUID

from sqlalchemy.ext.asyncio import AsyncSession

from app.db.models import AnalyticsEventRecord
from app.schemas.events import AnalyticsEvent

_FORBIDDEN_PROP_KEYS = frozenset(
    {"raw_input", "transcript", "access_token", "refresh_token", "authorization", "token"}
)


def _sanitize_props(props: dict[str, Any]) -> dict[str, Any]:
    return {k: v for k, v in props.items() if k.lower() not in _FORBIDDEN_PROP_KEYS}


class EventService:
    """Persists sanitized client analytics event batches."""

    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def ingest_batch(self, *, user_id: UUID, events: list[AnalyticsEvent]) -> int:
        """Bulk insert sanitized analytics events and return count inserted."""
        records = [
            AnalyticsEventRecord(
                user_id=user_id,
                name=ev.name,
                props=_sanitize_props(ev.props),
            )
            for ev in events
        ]
        self._session.add_all(records)
        await self._session.commit()
        return len(records)
