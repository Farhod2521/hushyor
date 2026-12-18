"""Entitlements — plan cheklovlari (HUSHYOR.md §6.6).

Barcha cheklovlar faqat shu modul orqali tekshiriladi.
"""

from enum import StrEnum

from pydantic import BaseModel

from app.core.config import settings


class Plan(StrEnum):
    FREE = "free"
    PREMIUM = "premium"


class Limits(BaseModel):
    max_children: int
    max_app_rules: int | None
    location_history_days: int
    schedules: bool
    gambling_block: bool


FREE = Limits(
    max_children=1,
    max_app_rules=2,
    location_history_days=1,
    schedules=False,
    gambling_block=False,
)
PREMIUM = Limits(
    max_children=3,
    max_app_rules=None,
    location_history_days=30,
    schedules=True,
    gambling_block=True,
)


def plan_of(user_plan: str) -> Plan:
    """Foydalanuvchi planini o'qiydi. MVP'da FORCE_PLAN ustuvor."""
    if settings.force_plan:
        return Plan(settings.force_plan)
    return Plan(user_plan)


def limits_for(user_plan: str) -> Limits:
    return PREMIUM if plan_of(user_plan) == Plan.PREMIUM else FREE


class EntitlementError(Exception):
    """Plan chegarasi oshsa ko'tariladi."""

    def __init__(self, code: str, message: str) -> None:
        super().__init__(message)
        self.code = code
        self.message = message


async def ensure_children_quota(user_plan: str, current_count: int) -> None:
    lim = limits_for(user_plan)
    if current_count >= lim.max_children:
        raise EntitlementError(
            "CHILDREN_LIMIT_REACHED",
            f"Plan limiti {lim.max_children} farzand",
        )
