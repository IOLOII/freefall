"""Qwen Omni realtime backend (Alibaba Model Studio, qwen3.8-omni-flash-realtime).

EXPERIMENTAL and UNTESTED against the live API: no DashScope key was
available when this was written. The app never offers or starts it; only the
CLI can select it with `live_provider = "qwen:..."`.

The DashScope realtime endpoint follows the OpenAI Realtime event shape
(session.update, input_audio_buffer.append, response.*), with two documented
differences handled here:

- images go in with `input_image_buffer.append` (raw base64 JPEG, at most
  2 per second, only after some audio has been appended), not as
  conversation items;
- auth is `Authorization: Bearer $DASHSCOPE_API_KEY` against
  wss://dashscope-intl.aliyuncs.com/api-ws/v1/realtime (Singapore; use
  dashscope.aliyuncs.com for mainland China via `base_urls.dashscope`).

Function calling on the realtime Omni models was not confirmed in the docs we
read. If the model never calls tools, use Gemini Live or OpenAI Realtime.
See the Live mode section of the README.
"""
from __future__ import annotations

import base64
import json

from websockets.exceptions import ConnectionClosed

from ..types import Frame, ToolSpec
from .base import LiveEvent
from .openai import OpenAIRealtimeBackend, usage_from

DEFAULT_BASE_URL = "https://dashscope-intl.aliyuncs.com/api-ws/v1"


class QwenOmniBackend(OpenAIRealtimeBackend):
    max_fps = 1.0
    audio_rate = 16_000
    prefers_crops = False
    vendor = "qwen"

    def url(self) -> str:
        return self.base_url.replace("https://", "wss://", 1) + f"/realtime?model={self.model}"

    def session_update(self, system: str, tools) -> dict:
        session = {
            "modalities": ["text", "audio"] if self.speak else ["text"],
            "instructions": system,
            "input_audio_format": "pcm16",
            "turn_detection": {
                "type": "server_vad",
                "silence_duration_ms": self.silence_ms,
                "create_response": False,
                "interrupt_response": True,
            },
            "input_audio_transcription": {"model": "gummy-realtime-v1"},
        }
        if tools:
            session["tools"] = [
                {"type": "function", "name": t.name, "description": t.description, "parameters": t.parameters}
                for t in tools
            ]
            session["tool_choice"] = "auto"
        return {"type": "session.update", "session": session}

    async def send_audio(self, pcm: bytes, rate: int) -> None:
        from .base import resample_pcm16

        await self._send(
            {"type": "input_audio_buffer.append", "audio": base64.b64encode(resample_pcm16(pcm, rate, 16000)).decode()}
        )

    async def send_frame(self, frame: Frame, note: str = "") -> bool:
        await self._send({"type": "input_image_buffer.append", "image": frame.b64()})
        self.frames_sent += 1
        return True


    async def events(self):
        """DashScope's realtime events differ from OpenAI's in two places:
        it needs an explicit response.create after a user transcript, and its
        text deltas are called response.text.delta."""
        while True:
            try:
                ev = json.loads(await self._ws.recv())
            except ConnectionClosed as exc:
                yield LiveEvent("error", text=f"closed ({exc.code})")
                yield LiveEvent("closed")
                return
            kind = ev.get("type", "")
            if kind == "conversation.item.input_audio_transcription.delta":
                yield LiveEvent("transcript_in", text=ev.get("delta", ""))
            elif kind == "conversation.item.input_audio_transcription.completed":
                yield LiveEvent("transcript_in", text=ev.get("transcript", ""), final=True)
                try:
                    await self._send({"type": "response.create"})
                except Exception as exc:
                    yield LiveEvent("error", text=f"response.create: {exc}")
            elif kind == "input_audio_buffer.speech_started":
                yield LiveEvent("activity", active=True)
            elif kind == "input_audio_buffer.speech_stopped":
                yield LiveEvent("activity", active=False)
            elif kind in ("response.text.delta", "response.output_text.delta", "response.output_audio_transcript.delta"):
                yield LiveEvent("transcript_out", text=ev.get("delta", ""))
            elif kind in ("response.audio.delta", "response.output_audio.delta"):
                if ev.get("delta"):
                    yield LiveEvent("audio_out", audio=base64.b64decode(ev["delta"]))
            elif kind == "response.function_call_arguments.done":
                try:
                    args = json.loads(ev.get("arguments") or "{}")
                except ValueError:
                    args = {"_raw": ev.get("arguments")}
                yield LiveEvent("tool_call", call_id=ev.get("call_id", ""), name=ev.get("name", ""), args=args)
            elif kind == "response.done":
                resp = ev.get("response") or {}
                if resp.get("status") == "cancelled":
                    yield LiveEvent("interrupted")
                if resp.get("usage"):
                    yield LiveEvent("usage", usage=usage_from(resp["usage"]))
                yield LiveEvent("turn_complete")
            elif kind == "error":
                err = ev.get("error") or {}
                yield LiveEvent("error", text=str(err.get("code") or err.get("message") or "error"))


def create(model: str, config, **kw) -> QwenOmniBackend:
    return QwenOmniBackend(
        model or "qwen3.8-omni-flash-realtime",
        api_key=config.api_key("dashscope"),
        base_url=config.base_url("dashscope") or DEFAULT_BASE_URL,
        **kw,
    )
