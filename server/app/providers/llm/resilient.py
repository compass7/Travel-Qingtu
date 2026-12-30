"""Primary-to-backup fallback LLM provider wrapper (TECH_SPEC.md Section 5.7)."""

from __future__ import annotations

import structlog

from app.providers.llm.base import LlmProvider, LlmResponse

logger = structlog.get_logger(__name__)


class FallbackLlmProvider:
    """Calls primary LLM provider; on exception falls back once to backup provider/model."""

    def __init__(
        self,
        *,
        primary: LlmProvider,
        fallback: LlmProvider,
        fallback_model: str,
    ) -> None:
        self._primary = primary
        self._fallback = fallback
        self._fallback_model = fallback_model

    async def complete_json(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        model: str,
        timeout_seconds: float = 30.0,
    ) -> LlmResponse:
        try:
            return await self._primary.complete_json(
                system_prompt=system_prompt,
                user_prompt=user_prompt,
                model=model,
                timeout_seconds=timeout_seconds,
            )
        except Exception as exc:
            logger.warning(
                "llm_primary_failed_switching_fallback",
                primary_model=model,
                fallback_model=self._fallback_model,
                error_type=type(exc).__name__,
            )
            return await self._fallback.complete_json(
                system_prompt=system_prompt,
                user_prompt=user_prompt,
                model=self._fallback_model,
                timeout_seconds=timeout_seconds,
            )
