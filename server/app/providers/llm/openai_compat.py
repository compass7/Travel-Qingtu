"""OpenAI-compatible async LLM provider with tenacity retries (5xx/timeout only)."""

from __future__ import annotations

import time
from typing import Any

import httpx
from tenacity import retry, retry_if_exception_type, stop_after_attempt, wait_exponential

from app.providers.llm.base import LlmResponse


class RetryableLlmError(Exception):
    """Raised on transient 5xx or timeout errors to trigger tenacity backoff."""


class OpenAiCompatLlmProvider:
    """Async OpenAI-compatible JSON completion client (DashScope Qwen / DeepSeek)."""

    def __init__(
        self,
        *,
        provider_name: str,
        base_url: str,
        api_key: str,
        http_client: httpx.AsyncClient,
    ) -> None:
        self._provider_name = provider_name
        self._base_url = base_url.rstrip("/")
        self._api_key = api_key
        self._http = http_client

    async def complete_json(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        model: str,
        timeout_seconds: float = 30.0,
    ) -> LlmResponse:
        """Call /chat/completions expecting strict JSON output with retry on 5xx/timeout."""
        return await self._call_with_retry(
            system_prompt=system_prompt,
            user_prompt=user_prompt,
            model=model,
            timeout_seconds=timeout_seconds,
        )

    @retry(
        retry=retry_if_exception_type((RetryableLlmError, httpx.TimeoutException)),
        wait=wait_exponential(multiplier=0.5, min=0.5, max=4.0),
        stop=stop_after_attempt(3),
        reraise=True,
    )
    async def _call_with_retry(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        model: str,
        timeout_seconds: float,
    ) -> LlmResponse:
        started = time.perf_counter()
        payload: dict[str, Any] = {
            "model": model,
            "temperature": 0.3,
            "response_format": {"type": "json_object"},
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ],
        }
        headers = {
            "Authorization": f"Bearer {self._api_key}",
            "Content-Type": "application/json",
        }
        resp = await self._http.post(
            f"{self._base_url}/chat/completions",
            headers=headers,
            json=payload,
            timeout=timeout_seconds,
        )
        if resp.status_code >= 500 or resp.status_code == 429:
            raise RetryableLlmError(f"{self._provider_name} transient HTTP {resp.status_code}")
        resp.raise_for_status()

        data = resp.json()
        choices = data.get("choices") or []
        content = str(choices[0]["message"]["content"]) if choices else ""
        usage = data.get("usage") or {}
        latency_ms = int((time.perf_counter() - started) * 1000)

        return LlmResponse(
            content=content,
            provider=self._provider_name,
            model=model,
            input_tokens=int(usage.get("prompt_tokens", 0)),
            output_tokens=int(usage.get("completion_tokens", 0)),
            latency_ms=latency_ms,
        )
