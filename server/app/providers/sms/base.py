"""Abstract SMS verification provider interface."""

from __future__ import annotations

from typing import Protocol


class SmsProvider(Protocol):
    """Protocol for sending and verifying mobile SMS login codes."""

    async def send_code(self, *, phone_e164: str) -> None:
        """Send a 6-digit verification code to the normalized E.164 phone."""

    async def verify_code(self, *, phone_e164: str, code: str) -> bool:
        """Verify whether the provided 6-digit code is valid for the phone."""
