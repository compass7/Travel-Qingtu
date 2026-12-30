"""Deterministic offline FakeAsrProvider for local dev and tests."""

from __future__ import annotations

from collections.abc import AsyncIterator

from app.providers.asr.base import AsrTranscriptEvent


class FakeAsrProvider:
    """Consumes audio chunks in memory (never writes disk) and emits sample Chinese text."""

    async def stream_transcribe(
        self,
        audio_chunks: AsyncIterator[bytes],
    ) -> AsyncIterator[AsrTranscriptEvent]:
        chunk_count = 0
        async for _chunk in audio_chunks:
            chunk_count += 1
            if chunk_count == 1:
                yield AsrTranscriptEvent(kind="partial", text="下个月想去大理玩三天")
        yield AsrTranscriptEvent(
            kind="final",
            text="下个月想和对象去大理玩三天，预算四千五，不想早起，想看洱海喝咖啡。",
        )
