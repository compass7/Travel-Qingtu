"""Alibaba Cloud NLS streaming ASR WebSocket adapter (pure in-memory, zero disk writes)."""

from __future__ import annotations

import asyncio
import json
import uuid
from collections.abc import AsyncIterator

import websockets

from app.providers.asr.base import AsrTranscriptEvent

ALIYUN_NLS_WSS_URL = "wss://nls-gateway-cn-shanghai.aliyuncs.com/ws/v1"


class AliyunAsrProvider:
    """Streams PCM 16kHz/16bit/mono frames in memory to Alibaba Cloud NLS WebSocket."""

    def __init__(
        self,
        *,
        app_key: str,
        token: str,
        endpoint: str = ALIYUN_NLS_WSS_URL,
    ) -> None:
        self._app_key = app_key
        self._token = token
        self._endpoint = endpoint

    async def stream_transcribe(
        self,
        audio_chunks: AsyncIterator[bytes],
    ) -> AsyncIterator[AsrTranscriptEvent]:
        task_id = uuid.uuid4().hex
        url = f"{self._endpoint}?token={self._token}"
        async with websockets.connect(url, open_timeout=5.0, close_timeout=3.0) as ws:
            start_cmd = {
                "header": {
                    "message_id": uuid.uuid4().hex,
                    "task_id": task_id,
                    "namespace": "SpeechTranscriber",
                    "name": "StartTranscription",
                    "appkey": self._app_key,
                },
                "payload": {
                    "format": "pcm",
                    "sample_rate": 16000,
                    "enable_intermediate_result": True,
                    "enable_punctuation_prediction": True,
                },
            }
            await ws.send(json.dumps(start_cmd))

            async def _sender() -> None:
                async for chunk in audio_chunks:
                    await ws.send(chunk)
                stop_cmd = {
                    "header": {
                        "message_id": uuid.uuid4().hex,
                        "task_id": task_id,
                        "namespace": "SpeechTranscriber",
                        "name": "StopTranscription",
                        "appkey": self._app_key,
                    }
                }
                await ws.send(json.dumps(stop_cmd))

            sender_task = asyncio.create_task(_sender())
            final_segments: list[str] = []
            try:
                async for raw_msg in ws:
                    if not isinstance(raw_msg, str):
                        continue
                    msg = json.loads(raw_msg)
                    name = (msg.get("header") or {}).get("name", "")
                    result_text = str((msg.get("payload") or {}).get("result", "")).strip()
                    if name == "TranscriptionResultChanged" and result_text:
                        yield AsrTranscriptEvent(kind="partial", text=result_text)
                    elif name == "SentenceEnd" and result_text:
                        final_segments.append(result_text)
                        yield AsrTranscriptEvent(kind="partial", text="".join(final_segments))
                    elif name == "TranscriptionCompleted":
                        break
            finally:
                if not sender_task.done():
                    sender_task.cancel()

            yield AsrTranscriptEvent(kind="final", text="".join(final_segments))
