"""Policy yig'uvchi (HUSHYOR.md §8.6).

Farzandning barcha qoidalarini bitta JSON hujjatga jamlaydi.
"""

import hashlib
from typing import Any

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.child import Child
from app.models.device import Device

DEFAULT_LOCATION = {"interval_sec": 300, "min_distance_m": 50}
DEFAULT_ALWAYS_ALLOWED = [
    "uz.hushyor.kids",
    "<default_dialer>",
    "<default_sms>",
]


class PolicyBuilder:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def build(self, child: Child, device: Device) -> dict[str, Any]:
        from app.models.app_rule import AppRule
        from app.models.schedule import Schedule
        from app.models.web_filter import WebFilter

        rules = (
            (
                await self._session.execute(
                    select(AppRule).where(AppRule.child_id == child.id)
                )
            )
            .scalars()
            .all()
        )
        schedules = (
            (
                await self._session.execute(
                    select(Schedule).where(
                        Schedule.child_id == child.id, Schedule.enabled.is_(True)
                    )
                )
            )
            .scalars()
            .all()
        )
        wf = await self._session.scalar(
            select(WebFilter).where(WebFilter.child_id == child.id)
        )
        overrides = []  # TODO: active_overrides (M2)
        places: list[dict[str, Any]] = []  # TODO: places (M3)

        pin_hash = None  # TODO: PIN (M2)
        policy: dict[str, Any] = {
            "version": child.policy_version,
            "timezone": "Asia/Tashkent",
            "pin": {"hash": pin_hash},
            "apps": [
                {
                    "package": r.package_name,
                    "mode": r.mode,
                    "daily_limit_minutes": r.daily_limit_minutes,
                    "days": r.days,
                }
                for r in rules
            ],
            "schedules": [
                {
                    "kind": s.kind,
                    "title": s.title,
                    "start": s.start_local.strftime("%H:%M"),
                    "end": s.end_local.strftime("%H:%M"),
                    "days": s.days,
                    "allowed_packages": s.allowed_packages,
                }
                for s in schedules
            ],
            "overrides": overrides,
            "web_filter": {
                "block_adult": wf.block_adult if wf else True,
                "block_gambling": (wf.block_gambling if wf else True)
                and child.parent.plan in ("premium",),
                "force_safe_search": wf.force_safe_search if wf else True,
                "custom_blocked": wf.custom_blocked if wf else [],
                "custom_allowed": wf.custom_allowed if wf else [],
                "blocklist_versions": {
                    "adult": 1,
                    "gambling": 1,
                },  # TODO: rebuild_blocklists worker (M2)
            },
            "gambling_auto_block": True,
            "always_allowed": DEFAULT_ALWAYS_ALLOWED,
            "places": places,
            "location": DEFAULT_LOCATION,
        }
        return policy

    @staticmethod
    def etag(policy: dict[str, Any]) -> str:
        raw = str(policy.get("version", 0)).encode()
        return f'"{hashlib.sha256(raw).hexdigest()[:16]}"'
