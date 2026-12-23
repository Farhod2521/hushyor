"""Ulash (pairing) API — ota-ona: kod yaratish va kuzatish (HUSHYOR.md §10, §8.3)."""

import hmac
import secrets
from datetime import UTC, datetime, timedelta
from typing import Annotated, Any

from fastapi import APIRouter, Depends, Header, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession
from uuid_utils import uuid7

from app.api.deps import CurrentUser
from app.api.v1.children import get_child
from app.core.security import hash_token
from app.db.redis import get_redis
from app.db.session import get_session
from app.models.child import Child
from app.models.command import Command
from app.models.device import Device
from app.services.pairing_store import PairingStore

router = APIRouter(prefix="/children", tags=["pairing"])

SESSION = Annotated[AsyncSession, Depends(get_session)]


class PairingCodeOut(BaseModel):
    code: str
    qr_payload: str
    expires_at: str


class DeviceOut(BaseModel):
    id: str
    manufacturer: str | None
    model: str | None
    os_version: int | None
    app_version: str | None
    paired_at: str
    last_seen_at: str | None
    battery_level: int | None
    is_charging: bool | None
    status: str
    protection: dict[str, Any]


@router.post("/{child_id}/pairing-code", response_model=PairingCodeOut)
async def create_pairing_code(
    child: Annotated[Child, Depends(get_child)],
    user: CurrentUser,
    session: SESSION,
) -> PairingCodeOut:
    store = PairingStore(get_redis())
    code = await store.create(child.id)
    expires_at = datetime.now(UTC) + timedelta(seconds=600)
    return PairingCodeOut(
        code=code,
        qr_payload=f"hushyor://pair?code={code}",
        expires_at=expires_at.isoformat(),
    )


@router.get("/{child_id}/pairing-code", response_model=PairingCodeOut | dict)
async def pairing_status(
    child: Annotated[Child, Depends(get_child)],
    user: CurrentUser,
) -> dict[str, Any]:
    """Faol kod holati; ota-ona 3 sekundda kuzatadi (§10)."""
    store = PairingStore(get_redis())
    active = await store.status_for(child.id)
    if active is None:
        return {"active": False}
    return {
        "active": True,
        "code": active["code"],
        "expires_in": active["expires_in"],
        "qr_payload": f"hushyor://pair?code={active['code']}",
    }


def _device_out(d: Device) -> DeviceOut:
    return DeviceOut(
        id=d.id,
        manufacturer=d.manufacturer,
        model=d.model,
        os_version=d.os_version,
        app_version=d.app_version,
        paired_at=d.paired_at.isoformat(),
        last_seen_at=d.last_seen_at.isoformat() if d.last_seen_at else None,
        battery_level=d.battery_level,
        is_charging=d.is_charging,
        status=d.status,
        protection=d.protection,
    )


@router.get("/{child_id}/devices", response_model=list[DeviceOut])
async def list_devices(
    child: Annotated[Child, Depends(get_child)],
    user: CurrentUser,
    session: SESSION,
) -> list[DeviceOut]:
    result = await session.execute(
        select(Device)
        .where(Device.child_id == child.id, Device.status == "active")
        .order_by(Device.paired_at)
    )
    return [_device_out(d) for d in result.scalars()]


@router.delete("/{child_id}/devices/{device_id}", status_code=204)
async def unlink_device(
    child_id: str,
    device_id: str,
    child: Annotated[Child, Depends(get_child)],
    user: CurrentUser,
    session: SESSION,
) -> None:
    device = await session.get(Device, device_id)
    if device is None or device.child_id != child_id:
        raise HTTPException(status_code=404, detail={
            "code": "DEVICE_NOT_FOUND", "message": "Qurilma topilmadi",
        })
    now = datetime.now(UTC)
    device.status = "unlinked"
    device.unlinked_at = now
    child.policy_version += 1
    # Oxirgi qurilmasi chiqarilgan farzand ro'yxatda qolmaydi: qayta ulanganda
    # u telefon egasining ismi bilan yangidan qo'shiladi.
    others = await session.scalar(
        select(func.count())
        .select_from(Device)
        .where(
            Device.child_id == child.id,
            Device.status == "active",
            Device.id != device.id,
        )
    )
    if not others:
        child.deleted_at = now
    session.add(
        Command(
            id=str(uuid7()),
            child_id=child.id,
            device_id=device.id,
            type="unlink",
        )
    )
    await session.commit()
