"""Abstract streaming ASR provider protocol."""

from __future__ import annotations

from collections.abc import AsyncIterator
from dataclasses import dataclass
from typing import Literal, Protocol, runtime_checkable


@dataclass(frozen=True, slots=True)
class AsrTranscriptEvent:
    """Transcript chunk emitted by streaming ASR provider."""

    kind: Literal["partial", "final"]
    text: str


@runtime_checkable
class AsrProvider(Protocol):
    """Protocol implemented by Aliyun/Volcengine and Fake streaming ASR providers."""

    def stream_transcribe(
        self,
        audio_chunks: AsyncIterator[bytes],
    ) -> AsyncIterator[AsrTranscriptEvent]:
        """Consume PCM 16kHz/16bit/mono chunks in memory and yield transcripts."""
        ...
