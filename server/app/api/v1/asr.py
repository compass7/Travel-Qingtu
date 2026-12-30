"""Streaming ASR WebSocket endpoint (/v1/asr/stream)."""

from __future__ import annotations

import json
from collections.abc import AsyncIterator
from typing import Annotated

from fastapi import APIRouter, Depends, WebSocket, WebSocketDisconnect

from app.api.deps import get_asr_service, get_ws_user_id
from app.core.config import Settings, get_settings
from app.core.errors import AppError
from app.services.asr_service import ASR_MAX_DURATION_SECONDS, AsrConcurrencyError, AsrService

router = APIRouter(prefix="/asr", tags=["asr"])


async def _read_pcm_chunks(websocket: WebSocket) -> AsyncIterator[bytes]:
    """Read upstream start -> binary PCM chunks -> stop from WebSocket purely in memory."""
    started = False
    while True:
        message = await websocket.receive()
        if message["type"] == "websocket.disconnect":
            return
        if "text" in message and message["text"] is not None:
            try:
                frame = json.loads(message["text"])
            except json.JSONDecodeError:
                continue
            msg_type = frame.get("type")
            if msg_type == "start":
                started = True
            elif msg_type == "stop":
                return
        elif "bytes" in message and message["bytes"] is not None and started:
            yield message["bytes"]


@router.websocket("/stream")
async def asr_stream(
    websocket: WebSocket,
    settings: Annotated[Settings, Depends(get_settings)],
    asr_service: Annotated[AsrService, Depends(get_asr_service)],
) -> None:
    """Proxy PCM 16kHz/16bit/mono audio in memory to streaming ASR provider."""
    await websocket.accept()
    try:
        user_id = get_ws_user_id(websocket, settings)
    except AppError as exc:
        await websocket.send_json({"type": "error", "code": "UNAUTHORIZED", "message": exc.message})
        await websocket.close(code=4401)
        return

    try:
        await asr_service.consume_quota(user_id=user_id)
    except AppError as exc:
        await websocket.send_json(
            {"type": "error", "code": "QUOTA_EXCEEDED", "message": exc.message}
        )
        await websocket.close(code=4429)
        return

    try:
        async with asr_service.acquire_stream_slot(user_id=user_id):
            async for event in asr_service.transcribe(
                audio_chunks=_read_pcm_chunks(websocket),
                timeout_seconds=ASR_MAX_DURATION_SECONDS,
            ):
                await websocket.send_json({"type": event.kind, "text": event.text})
    except AsrConcurrencyError as exc:
        await websocket.send_json({"type": "error", "code": "QUOTA_EXCEEDED", "message": str(exc)})
        await websocket.close(code=4429)
    except TimeoutError:
        await websocket.send_json(
            {"type": "error", "code": "TIMEOUT", "message": "单次语音最长 60 秒，已自动结束"}
        )
        await websocket.close(code=4408)
    except WebSocketDisconnect:
        return
    except Exception:
        await websocket.send_json(
            {
                "type": "error",
                "code": "ASR_UNAVAILABLE",
                "message": "语音服务暂不可用，请切换文字输入",
            }
        )
        await websocket.close(code=1011)
