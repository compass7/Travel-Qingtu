"""Multi-turn travel intent parsing with LLM validation retries and rule-based fallback."""

from __future__ import annotations

import re
from uuid import UUID

from fastapi import status
from pydantic import ValidationError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings
from app.core.errors import AppError, ErrorCode
from app.db.models import AiCall
from app.domain.models import TravelIntent
from app.providers.llm.base import LlmProvider, LlmResponse
from app.schemas.intent import ChatMessage, IntentParseResponse
from app.services.generation.prompts import (
    INTENT_PROMPT_VERSION,
    INTENT_SYSTEM_PROMPT,
    build_intent_user_prompt,
)

_MAX_SCHEMA_RETRIES = 2

_BLOCKED_KEYWORDS = (
    "走私",
    "毒品",
    "偷渡",
    "赌博",
    "制毒",
    "炸药",
    "枪支",
)

_KNOWN_CITIES: tuple[tuple[str, str], ...] = (
    ("京都", "日本 · 京都"),
    ("冲绳", "日本 · 冲绳"),
    ("东京", "日本 · 东京"),
    ("大阪", "日本 · 大阪"),
    ("大理", "云南 · 大理"),
    ("丽江", "云南 · 丽江"),
    ("阿勒泰", "新疆 · 阿勒泰"),
    ("泉州", "福建 · 泉州"),
    ("冰岛", "冰岛 · 南岸"),
    ("瑞士", "瑞士 · 琉森"),
    ("成都", "四川 · 成都"),
    ("厦门", "福建 · 厦门"),
    ("青岛", "山东 · 青岛"),
    ("杭州", "浙江 · 杭州"),
    ("西安", "陕西 · 西安"),
    ("三亚", "海南 · 三亚"),
)

_CN_DIGIT_MAP: dict[str, int] = {
    "一": 1,
    "二": 2,
    "两": 2,
    "三": 3,
    "四": 4,
    "五": 5,
    "六": 6,
    "七": 7,
    "八": 8,
    "九": 9,
    "十": 10,
}


def _check_content_safety(text: str) -> None:
    """Reject illegal or dangerous travel requests with 400 CONTENT_BLOCKED."""
    for kw in _BLOCKED_KEYWORDS:
        if kw in text:
            raise AppError(
                status_code=status.HTTP_400_BAD_REQUEST,
                code=ErrorCode.CONTENT_BLOCKED,
                message="抱歉，您的请求包含不安全或不合规内容，无法为您规划行程",
            )


def _extract_days(text: str) -> int | None:
    digit_match = re.search(r"(\d{1,2})\s*[天日]", text)
    if digit_match:
        val = int(digit_match.group(1))
        if 1 <= val <= 10:
            return val
    cn_match = re.search(r"([一二两三四五六七八九十])\s*[天日]", text)
    if cn_match:
        return _CN_DIGIT_MAP.get(cn_match.group(1))
    return None


def _extract_budget(text: str) -> int | None:
    num_match = re.search(
        r"(?:预算|大概|左右|控制在|人均|花费)?\s*(\d{3,6})\s*(?:元|块|rmb)?", text
    )
    if num_match:
        val = int(num_match.group(1))
        if val >= 300:
            return val
    cn_thousand = re.search(r"([一二两三四五六七八九])\s*千\s*([一二三四五六七八九])?", text)
    if cn_thousand:
        thousands = _CN_DIGIT_MAP[cn_thousand.group(1)] * 1000
        hundreds = _CN_DIGIT_MAP[cn_thousand.group(2)] * 100 if cn_thousand.group(2) else 0
        return thousands + hundreds
    cn_wan = re.search(r"([一二两三四五])\s*万", text)
    if cn_wan:
        return _CN_DIGIT_MAP[cn_wan.group(1)] * 10000
    return None


def parse_intent_fallback(raw_text: str) -> IntentParseResponse:
    """Deterministic rule-based fallback parser ported from prototype data.js."""
    text = raw_text.strip()
    destination: str | None = None
    for keyword, full_name in _KNOWN_CITIES:
        if keyword in text:
            destination = full_name
            break

    days_count = _extract_days(text)
    budget = _extract_budget(text)

    companions: str | None = None
    if re.search(r"对象|情侣|男朋友|女朋友|老公|老婆|蜜月", text):
        companions = "情侣双人"
    elif re.search(r"一个人|独自|自己|solo", text, flags=re.IGNORECASE):
        companions = "独自出行"
    elif re.search(r"孩子|亲子|宝宝|家庭|爸妈|父母", text):
        companions = "亲子家庭"
    elif re.search(r"朋友|闺蜜|兄弟|同学", text):
        companions = "好友同行"

    rhythm: str | None = None
    if re.search(r"慢|松弛|不想早起|轻松|睡懒觉|发呆", text):
        rhythm = "松弛慢游"
    elif re.search(r"打卡|特种兵|充实|多玩", text):
        rhythm = "充实打卡"
    elif re.search(r"张弛有度|适中", text):
        rhythm = "张弛有度"

    styles: list[str] = []
    if re.search(r"海|山|自然|雪山|风景|晨雾|湖|蓝水|洱海", text):
        styles.append("自然风光")
    if re.search(r"吃|美食|料理|火锅|阿古猪|小吃|古早味", text):
        styles.append("地道美食")
    if re.search(r"古|人文|历史|寺|博物馆|建筑", text):
        styles.append("人文历史")
    if re.search(r"咖啡|逛店|发呆|书店", text):
        styles.append("咖啡逛店")
    if re.search(r"小众|避开|人少|秘境", text):
        styles.append("小众秘境")
    if re.search(r"拍照|出片|摄影", text):
        styles.append("摄影出片")
    if re.search(r"温泉|泡汤|疗愈", text):
        styles.append("温泉疗愈")

    constraints: list[str] = []
    if re.search(r"不想早起|不早起|睡懒觉", text):
        constraints.append("不想早起")
    if re.search(r"少走路|少步行|不想走太多", text):
        constraints.append("少步行")
    if re.search(r"避开.*排队|不排队|避开网红", text):
        constraints.append("避开排长队的网红店")

    intent = TravelIntent(
        destination=destination,
        days_count=days_count,
        companions=companions,
        budget=budget,
        rhythm=rhythm,
        styles=styles,
        constraints=constraints,
    )
    return _normalize_missing_and_followup(IntentParseResponse(intent=intent))


def _normalize_missing_and_followup(parsed: IntentParseResponse) -> IntentParseResponse:
    """Enforce mandatory destination & days_count checks (TECH_SPEC.md 5.4)."""
    missing = list(parsed.missing)
    if parsed.intent.destination is None and "destination" not in missing:
        missing.insert(0, "destination")
    if parsed.intent.days_count is None and "days_count" not in missing:
        missing.append("days_count")

    follow_up = parsed.follow_up
    if "destination" in missing and "days_count" in missing:
        follow_up = follow_up or "想去哪个城市、大概计划玩几天呢？"
    elif "destination" in missing:
        follow_up = follow_up or "你心里有想去的目的地吗？告诉我城市或地区就可以。"
    elif "days_count" in missing:
        follow_up = follow_up or "这次打算玩几天呢？（支持 1–10 天）"

    return IntentParseResponse(intent=parsed.intent, missing=missing, follow_up=follow_up)


class IntentService:
    """Parses multi-turn chat or voice transcript into structured TravelIntent."""

    def __init__(
        self,
        *,
        session: AsyncSession,
        llm_provider: LlmProvider,
        settings: Settings,
    ) -> None:
        self._session = session
        self._llm = llm_provider
        self._settings = settings

    async def parse_messages(
        self,
        *,
        user_id: UUID,
        messages: list[ChatMessage],
    ) -> IntentParseResponse:
        """Run safety check, fast LLM parsing with schema retries, and fallback on failure."""
        combined_user_text = "\n".join(m.content for m in messages if m.role == "user")
        _check_content_safety(combined_user_text)

        conversation_lines = "\n".join(f"{m.role}: {m.content}" for m in messages)
        last_error: str | None = None
        last_resp: LlmResponse | None = None

        for attempt in range(_MAX_SCHEMA_RETRIES + 1):
            user_prompt = build_intent_user_prompt(
                conversation_lines,
                validation_error=last_error,
            )
            try:
                last_resp = await self._llm.complete_json(
                    system_prompt=INTENT_SYSTEM_PROMPT,
                    user_prompt=user_prompt,
                    model=self._settings.llm_fast_model,
                    timeout_seconds=8.0,
                )
                parsed = IntentParseResponse.model_validate_json(last_resp.content)
                await self._record_ai_call(
                    user_id=user_id,
                    resp=last_resp,
                    retries=attempt,
                    ok=True,
                    error_code=None,
                )
                return _normalize_missing_and_followup(parsed)
            except (ValidationError, ValueError) as exc:
                last_error = str(exc)[:300]
                if attempt == _MAX_SCHEMA_RETRIES:
                    await self._record_ai_call(
                        user_id=user_id,
                        resp=last_resp,
                        retries=attempt,
                        ok=False,
                        error_code=ErrorCode.LLM_INVALID_OUTPUT,
                    )
            except Exception:
                await self._record_ai_call(
                    user_id=user_id,
                    resp=last_resp,
                    retries=attempt,
                    ok=False,
                    error_code=ErrorCode.LLM_TIMEOUT,
                )
                break

        return parse_intent_fallback(combined_user_text)

    async def _record_ai_call(
        self,
        *,
        user_id: UUID,
        resp: LlmResponse | None,
        retries: int,
        ok: bool,
        error_code: ErrorCode | None,
    ) -> None:
        call = AiCall(
            user_id=user_id,
            kind="intent",
            provider=resp.provider if resp else self._settings.llm_provider,
            model=resp.model if resp else self._settings.llm_fast_model,
            prompt_version=INTENT_PROMPT_VERSION,
            input_tokens=resp.input_tokens if resp else None,
            output_tokens=resp.output_tokens if resp else None,
            latency_ms=resp.latency_ms if resp else None,
            retries=retries,
            ok=ok,
            error_code=str(error_code) if error_code else None,
        )
        self._session.add(call)
        await self._session.commit()
