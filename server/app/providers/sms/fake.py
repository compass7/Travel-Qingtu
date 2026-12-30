"""Deterministic development/MVP SMS provider accepting any 6-digit code."""

from __future__ import annotations

import re

_SIX_DIGITS_RE = re.compile(r"^\d{6}$")


class AnySixDigitSmsProvider:
    """Offline-friendly SMS provider that accepts any 6-digit numeric verification code."""

    async def send_code(self, *, phone_e164: str) -> None:
        """No-op send for local/MVP verification mode."""
        _ = phone_e164

    async def verify_code(self, *, phone_e164: str, code: str) -> bool:
        """Accept any 6-digit numeric code."""
        _ = phone_e164
        return bool(_SIX_DIGITS_RE.fullmatch(code.strip()))
