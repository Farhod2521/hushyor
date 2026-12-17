"""arq vazifalari (§6.7).

M0'da placeholder; bosqichlar bilan real vazifalar qo'shiladi.
"""

from typing import Any

from app.core.logging import get_logger

logger = get_logger(__name__)


async def noop(ctx: dict[str, Any]) -> str:
    """arq kamida bitta funksiya talab qiladi (M1'da real vazifalar bilan almashtiriladi)."""
    return "ok"
