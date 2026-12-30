"""Intent parsing endpoint (/v1/intent/parse)."""

from __future__ import annotations

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends

from app.api.deps import get_current_user_id, get_intent_service, get_quota_service
from app.schemas.intent import IntentParseRequest, IntentParseResponse
from app.services.intent_service import IntentService
from app.services.quota_service import QuotaService

router = APIRouter(prefix="/intent", tags=["intent"])


@router.post(
    "/parse",
    operation_id="parseIntent",
    summary="Extract structured travel intent from chat messages or voice transcript",
)
async def parse_intent(
    body: IntentParseRequest,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
    quota_service: Annotated[QuotaService, Depends(get_quota_service)],
    intent_service: Annotated[IntentService, Depends(get_intent_service)],
) -> IntentParseResponse:
    """Consume daily intent quota and parse structured travel intent."""
    await quota_service.consume(user_id=user_id, kind="intent")
    return await intent_service.parse_messages(user_id=user_id, messages=body.messages)
