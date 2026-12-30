"""DeepSeek LLM provider (OpenAI-compatible backup endpoint)."""

from __future__ import annotations

import httpx

from app.providers.llm.openai_compat import OpenAiCompatLlmProvider

DEEPSEEK_BASE_URL = "https://api.deepseek.com/v1"


class DeepSeekLlmProvider(OpenAiCompatLlmProvider):
    """Backup LLM provider backed by DeepSeek."""

    def __init__(self, *, api_key: str, http_client: httpx.AsyncClient) -> None:
        super().__init__(
            provider_name="deepseek",
            base_url=DEEPSEEK_BASE_URL,
            api_key=api_key,
            http_client=http_client,
        )
