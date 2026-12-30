"""Alibaba Cloud DashScope Paraformer streaming ASR WebSocket adapter (in-memory only)."""

from __future__ import annotations

import asyncio
import contextlib
import json
import ssl
import uuid
from collections.abc import AsyncIterator
from typing import Any

import certifi
import websockets

from app.providers.asr.base import AsrTranscriptEvent

DASHSCOPE_ASR_WSS_URL = "wss://dashscope.aliyuncs.com/api-ws/v1/inference"


class DashScopeAsrProvider:
    """Streams PCM 16kHz/16bit/mono frames in memory to DashScope realtime ASR."""

    def __init__(
        self,
        *,
        api_key: str,
        model: str = "paraformer-realtime-v2",
        endpoint: str = DASHSCOPE_ASR_WSS_URL,
    ) -> None:
        self._api_key = api_key
        self._model = model
        self._endpoint = endpoint

    async def stream_transcribe(
        self,
        audio_chunks: AsyncIterator[bytes],
    ) -> AsyncIterator[AsrTranscriptEvent]:
        task_id = uuid.uuid4().hex
        headers = {"Authorization": f"Bearer {self._api_key}"}
        ssl_context = ssl.create_default_context(cafile=certifi.where())

        async with websockets.connect(
            self._endpoint,
            additional_headers=headers,
            open_timeout=8.0,
            close_timeout=3.0,
            proxy=None,
            ssl=ssl_context,
        ) as ws:
            run_task_cmd = {
                "header": {
                    "action": "run-task",
                    "task_id": task_id,
                    "streaming": "duplex",
                },
                "payload": {
                    "task_group": "audio",
                    "task": "asr",
                    "function": "recognition",
                    "model": self._model,
                    "parameters": {
                        "format": "pcm",
                        "sample_rate": 16000,
                        "language_hints": ["zh", "en"],
                    },
                    "input": {},
                },
            }
            await ws.send(json.dumps(run_task_cmd))

            # Wait for task-started before sending binary PCM frames (required by DashScope)
            started_raw = await asyncio.wait_for(ws.recv(), timeout=6.0)
            started_msg = json.loads(started_raw) if isinstance(started_raw, str) else {}
            started_event = (started_msg.get("header") or {}).get("event", "")
            if started_event != "task-started":
                err_msg = (started_msg.get("header") or {}).get("error_message", "ASR start failed")
                raise RuntimeError(str(err_msg))

            async def _sender() -> None:
                async for chunk in audio_chunks:
                    if chunk:
                        await ws.send(chunk)
                finish_cmd = {
                    "header": {
                        "action": "finish-task",
                        "task_id": task_id,
                        "streaming": "duplex",
                    },
                    "payload": {"input": {}},
                }
                await ws.send(json.dumps(finish_cmd))

            sender_task = asyncio.create_task(_sender())
            committed: list[str] = []
            current_sentence = ""
            last_emitted = ""

            try:
                async for raw_msg in ws:
                    if not isinstance(raw_msg, str):
                        continue
                    msg: dict[str, Any] = json.loads(raw_msg)
                    header = msg.get("header") or {}
                    event = str(header.get("event", ""))

                    if event == "result-generated":
                        output = (msg.get("payload") or {}).get("output") or {}
                        sentence = output.get("sentence") or {}
                        text = str(sentence.get("text", "")).strip()
                        is_end = bool(sentence.get("sentence_end", False))

                        if is_end:
                            if text:
                                committed.append(text)
                            current_sentence = ""
                        else:
                            current_sentence = text

                        combined = "".join(committed) + current_sentence
                        if combined and combined != last_emitted:
                            last_emitted = combined
                            yield AsrTranscriptEvent(kind="partial", text=combined)
                    elif event == "task-finished":
                        break
                    elif event == "task-failed":
                        err_msg = str(header.get("error_message", "DashScope ASR task failed"))
                        raise RuntimeError(err_msg)
            finally:
                if not sender_task.done():
                    sender_task.cancel()
                    with contextlib.suppress(asyncio.CancelledError):
                        await sender_task

            final_text = ("".join(committed) + current_sentence).strip()
            yield AsrTranscriptEvent(kind="final", text=final_text)
