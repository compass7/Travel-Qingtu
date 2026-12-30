"""Abstract LLM provider interface and telemetry metadata."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Protocol, runtime_checkable


@dataclass(frozen=True, slots=True)
class LlmResponse:
    """Raw structured text response plus usage telemetry from an LLM call."""

    content: str
    provider: str
    model: str
    input_tokens: int
    output_tokens: int
    latency_ms: int


@runtime_checkable
class LlmProvider(Protocol):
    """Protocol implemented by Qwen, DeepSeek, and Fake LLM providers."""

    async def complete_json(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        model: str,
        timeout_seconds: float = 30.0,
    ) -> LlmResponse:
        """Invoke chat completion expecting a JSON string response."""
        ...
