"""Streaming ASR WebSocket proxy service (in-memory only, 60s cap, 1 conn/user)."""

from __future__ import annotations

import asyncio
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from uuid import UUID

from app.providers.asr.base import AsrProvider, AsrTranscriptEvent
from app.services.quota_service import QuotaService

ASR_MAX_DURATION_SECONDS = 60.0

_ACTIVE_ASR_USERS: set[UUID] = set()


class AsrConcurrencyError(Exception):
    """Raised when a user attempts more than 1 concurrent ASR stream."""


class AsrService:
    """Enforces ASR quota, single-connection concurrency, and pure in-memory streaming."""

    def __init__(
        self,
        *,
        asr_provider: AsrProvider,
        quota_service: QuotaService,
    ) -> None:
        self._asr = asr_provider
        self._quota = quota_service

    async def consume_quota(self, *, user_id: UUID) -> int:
        """Consume one daily ASR slot (30/day)."""
        return await self._quota.consume(user_id=user_id, kind="asr")

    @asynccontextmanager
    async def acquire_stream_slot(self, *, user_id: UUID) -> AsyncIterator[None]:
        """Ensure max 1 concurrent ASR WebSocket connection per user."""
        if user_id in _ACTIVE_ASR_USERS:
            raise AsrConcurrencyError("同一时间仅支持一路语音识别，请先结束当前录音")
        _ACTIVE_ASR_USERS.add(user_id)
        try:
            yield
        finally:
            _ACTIVE_ASR_USERS.discard(user_id)

    async def transcribe(
        self,
        *,
        audio_chunks: AsyncIterator[bytes],
        timeout_seconds: float = ASR_MAX_DURATION_SECONDS,
    ) -> AsyncIterator[AsrTranscriptEvent]:
        """Forward PCM audio chunks purely in memory with a hard 60s timeout."""
        async with asyncio.timeout(timeout_seconds):
            async for event in self._asr.stream_transcribe(audio_chunks):
                yield event
