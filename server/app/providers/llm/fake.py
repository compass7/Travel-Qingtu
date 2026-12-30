"""Deterministic offline FakeLlmProvider supporting intent, outline, and day tasks."""

from __future__ import annotations

import json
import re

from app.providers.llm.base import LlmResponse


class FakeLlmProvider:
    """Returns valid deterministic JSON responses for intent, outline, and day generation."""

    def __init__(self, *, canned_response: dict[str, object] | None = None) -> None:
        self._canned_response = canned_response

    async def complete_json(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        model: str,
        timeout_seconds: float = 30.0,
    ) -> LlmResponse:
        _ = (system_prompt, timeout_seconds)
        if self._canned_response is not None:
            payload: dict[str, object] = self._canned_response
        elif "[TASK:OUTLINE]" in user_prompt:
            payload = self._build_fake_outline(user_prompt)
        elif "[TASK:DAY:" in user_prompt:
            payload = self._build_fake_day(user_prompt)
        elif "[TASK:AI_EDIT]" in user_prompt:
            payload = {
                "ops": [
                    {
                        "op": "add_node",
                        "node": {
                            "time": "16:30",
                            "category": "food",
                            "title": "海景手冲咖啡馆",
                            "area": "海岸线",
                            "desc": "临海露台，适合下午吹风看日落。",
                            "duration_min": 60,
                            "cost": 98,
                            "alternatives": [],
                        },
                    }
                ]
            }
        else:
            payload = {
                "intent": {
                    "destination": "云南 · 大理",
                    "days_count": 3,
                    "start_date": None,
                    "companions": "情侣双人",
                    "budget": 4500,
                    "rhythm": "松弛慢游",
                    "styles": ["自然风光", "咖啡逛店"],
                    "constraints": ["不想早起"],
                },
                "missing": ["start_date"],
                "follow_up": "打算什么时候出发呢？没想好也可以先跳过。",
            }

        content = json.dumps(payload, ensure_ascii=False)
        return LlmResponse(
            content=content,
            provider="fake",
            model=model,
            input_tokens=180,
            output_tokens=220,
            latency_ms=15,
        )

    @staticmethod
    def _build_fake_outline(user_prompt: str) -> dict[str, object]:
        days_match = re.search(r"天数：(\d+)", user_prompt)
        days_count = int(days_match.group(1)) if days_match else 3
        days_count = max(1, min(10, days_count))
        days = [
            {
                "day_num": idx,
                "theme": f"第 {idx} 天 · 慢游探索与地道风味",
                "area": f"核心片区 {idx}",
                "pace": "10:30 出发，节奏舒缓",
            }
            for idx in range(1, days_count + 1)
        ]
        return {
            "tagline": "顺路、松弛、带预算的专属定制行程",
            "days": days,
        }

    @staticmethod
    def _build_fake_day(user_prompt: str) -> dict[str, object]:
        day_match = re.search(r"\[TASK:DAY:(\d+)\]", user_prompt)
        day_num = int(day_match.group(1)) if day_match else 1
        return {
            "day_num": day_num,
            "title": f"第 {day_num} 天 · 海岸与咖啡慢时光",
            "pace_note": "10:30 出发 · 3 个精选点位 · 动线顺路",
            "nodes": [
                {
                    "time": "10:30",
                    "category": "sight",
                    "title": f"第 {day_num} 天核心观景地",
                    "area": f"核心片区 {day_num}",
                    "desc": "视野开阔、避开人潮的精选观景体验。",
                    "duration_min": 90,
                    "cost": 60,
                    "alternatives": [
                        {
                            "title": f"第 {day_num} 天小众替代景点",
                            "category": "sight",
                            "description": "同区域安静小众打卡点",
                            "duration_min": 75,
                            "cost": 40,
                        }
                    ],
                },
                {
                    "time": "12:30",
                    "category": "food",
                    "title": f"第 {day_num} 天地道风味馆",
                    "area": f"核心片区 {day_num}",
                    "desc": "本地口碑餐厅，食材新鲜不踩雷。",
                    "duration_min": 75,
                    "cost": 180,
                    "alternatives": [
                        {
                            "title": f"第 {day_num} 天景观咖啡简餐",
                            "category": "food",
                            "description": "窗景极佳的轻食咖啡馆",
                            "duration_min": 60,
                            "cost": 120,
                        }
                    ],
                },
                {
                    "time": "15:00",
                    "category": "stay",
                    "title": f"第 {day_num} 天精品设计民宿",
                    "area": f"核心片区 {day_num}",
                    "desc": "位置便利，方便傍晚散步与休整。",
                    "duration_min": 60,
                    "cost": 680,
                    "alternatives": [
                        {
                            "title": f"第 {day_num} 天口碑精品酒店",
                            "category": "stay",
                            "description": "设施完善，安静舒适",
                            "duration_min": 60,
                            "cost": 760,
                        }
                    ],
                },
            ],
        }
