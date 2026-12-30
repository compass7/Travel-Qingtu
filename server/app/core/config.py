"""Application settings loaded via pydantic-settings."""

from __future__ import annotations

import secrets
from functools import lru_cache
from typing import Literal

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Runtime configuration for QingTu FastAPI backend."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        case_sensitive=False,
    )

    app_env: Literal["local", "staging", "prod", "test"] = "local"
    log_level: str = "INFO"
    cors_origins: list[str] = Field(
        default_factory=lambda: ["http://localhost:8765", "http://127.0.0.1:8765"]
    )

    # PostgreSQL 16 (asyncpg)
    database_url: str = "postgresql+asyncpg://qingtu:qingtu_dev_password@127.0.0.1:5432/qingtu"
    db_pool_size: int = 5
    db_max_overflow: int = 10

    # JWT & Auth (set JWT_SECRET explicitly in staging/prod)
    jwt_secret: str = Field(default_factory=lambda: secrets.token_urlsafe(32))
    jwt_algorithm: str = "HS256"
    jwt_access_ttl_seconds: int = 900
    jwt_refresh_ttl_days: int = 30
    sms_verification_mode: Literal["any_6_digits", "provider"] = "any_6_digits"
    sms_cooldown_seconds: int = 60
    allow_any_sms_code_in_prod: bool = False

    # Providers (default to deterministic fake for offline dev & CI)
    llm_provider: Literal["fake", "qwen", "deepseek"] = "fake"
    llm_fast_model: str = "qwen-turbo"
    llm_main_model: str = "qwen-plus"
    llm_fallback_provider: Literal["fake", "deepseek", "qwen"] = "deepseek"
    llm_fallback_model: str = "deepseek-chat"
    dashscope_api_key: str = ""
    deepseek_api_key: str = ""

    asr_provider: Literal["fake", "aliyun", "dashscope"] = "fake"
    dashscope_asr_model: str = "paraformer-realtime-v2"
    aliyun_asr_app_key: str = ""
    aliyun_asr_token: str = ""

    maps_provider: Literal["fake", "amap"] = "fake"
    amap_web_key: str = ""
    amap_max_concurrency: int = 8

    # Daily quotas per user (TECH_SPEC.md Section 9.4)
    quota_generate_daily: int = 5
    quota_ai_edit_daily: int = 30
    quota_intent_daily: int = 100
    quota_asr_daily: int = 30

    # Observability
    sentry_dsn: str = ""


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Return cached settings instance."""
    return Settings()
