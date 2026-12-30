"""Alibaba DashScope Qwen LLM provider (OpenAI-compatible endpoint)."""

from __future__ import annotations

import httpx

from app.providers.llm.openai_compat import OpenAiCompatLlmProvider

DASHSCOPE_BASE_URL = "https://dashscope.aliyuncs.com/compatible-mode/v1"


class QwenLlmProvider(OpenAiCompatLlmProvider):
    """Primary domestic LLM provider backed by Alibaba DashScope."""

    def __init__(self, *, api_key: str, http_client: httpx.AsyncClient) -> None:
        super().__init__(
            provider_name="qwen",
            base_url=DASHSCOPE_BASE_URL,
            api_key=api_key,
            http_client=http_client,
        )
