"""Farzandlar CRUD API (ota-ona, HUSHYOR.md §8.3)."""

from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession
from uuid_utils import uuid7

from app.api.deps import CurrentUser
from app.core.entitlements import EntitlementError, ensure_children_quota
from app.db.session import get_session
from app.models.child import Child
from app.models.device import Device

router = APIRouter(prefix="/children", tags=["children"])

AVATARS = {
    "boy_1", "boy_2", "boy_3", "boy_4",
    "girl_1", "girl_2", "girl_3", "girl_4",
}

BIRTH_YEAR_MIN = 2000
BIRTH_YEAR_MAX = datetime.now(UTC).year - 2


class ChildIn(BaseModel):
    name: str = Field(min_length=1, max_length=64)
    birth_year: int = Field(ge=BIRTH_YEAR_MIN, le=BIRTH_YEAR_MAX)
    avatar: str = Field(max_length=16)


class ChildPatch(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=64)
    birth_year: int | None = Field(default=None, ge=BIRTH_YEAR_MIN, le=BIRTH_YEAR_MAX)
    avatar: str | None = Field(default=None, max_length=16)


class ChildOut(BaseModel):
    id: str
    name: str
    birth_year: int
    avatar: str
    policy_version: int
    # Ulangan qurilmalar soni va ulardan eng so'nggi aloqa vaqti.
    device_count: int = 0
    last_seen_at: str | None = None


def _child_out(
    c: Child, device_count: int = 0, last_seen: datetime | None = None
) -> ChildOut:
    return ChildOut(
        id=c.id,
        name=c.name,
        birth_year=c.birth_year,
        avatar=c.avatar,
        policy_version=c.policy_version,
        device_count=device_count,
        last_seen_at=last_seen.isoformat() if last_seen else None,
    )


def _bump_policy_version(c: Child) -> None:
    """Ma'lumot o'zgarganda qurilmaga beriladigan policy versiyasi oshadi (§8.6)."""
    c.policy_version += 1


async def get_child(
    child_id: str,
    user: CurrentUser,
    session: Annotated[AsyncSession, Depends(get_session)],
) -> Child:
    """Egalik tekshiruvi: faqat o'zining farzandini ko'radi (§14.1)."""
    child = await session.get(Child, child_id)
    if child is None or child.parent_id != user.id or child.deleted_at is not None:
        raise HTTPException(status_code=404, detail={
            "code": "CHILD_NOT_FOUND", "message": "Farzand topilmadi",
        })
    return child


ChildDep = Annotated[Child, Depends(get_child)]


@router.get("", response_model=list[ChildOut])
async def list_children(
    user: CurrentUser,
    session: Annotated[AsyncSession, Depends(get_session)],
) -> list[ChildOut]:
    children = list(
        await session.scalars(
            select(Child)
            .where(Child.parent_id == user.id, Child.deleted_at.is_(None))
            .order_by(Child.created_at)
        )
    )
    stats: dict[str, tuple[int, datetime | None]] = {}
    if children:
        rows = await session.execute(
            select(Device.child_id, func.count(), func.max(Device.last_seen_at))
            .where(
                Device.child_id.in_([c.id for c in children]),
                Device.status == "active",
            )
            .group_by(Device.child_id)
        )
        stats = {cid: (int(n), seen) for cid, n, seen in rows}
    return [_child_out(c, *stats.get(c.id, (0, None))) for c in children]


@router.post("", response_model=ChildOut, status_code=201)
async def create_child(
    body: ChildIn,
    user: CurrentUser,
    session: Annotated[AsyncSession, Depends(get_session)],
) -> ChildOut:
    if body.avatar not in AVATARS:
        raise HTTPException(status_code=422, detail={
            "code": "BAD_AVATAR", "message": f"Avatar {sorted(AVATARS)} dan biri bo'lsin",
        })
    count = await session.scalar(
        select(func.count())
        .select_from(Child)
        .where(Child.parent_id == user.id, Child.deleted_at.is_(None))
    )
    try:
        await ensure_children_quota(user.plan, int(count or 0))
    except EntitlementError as e:
        raise HTTPException(status_code=403, detail={
            "code": e.code, "message": e.message,
        }) from e

    child = Child(
        id=str(uuid7()),
        parent_id=user.id,
        name=body.name.strip(),
        birth_year=body.birth_year,
        avatar=body.avatar,
    )
    session.add(child)
    await session.commit()
    await session.refresh(child)
    return _child_out(child)


@router.get("/{child_id}", response_model=ChildOut)
async def get_one(child: ChildDep) -> ChildOut:
    return _child_out(child)


@router.patch("/{child_id}", response_model=ChildOut)
async def patch_child(
    body: ChildPatch,
    child: ChildDep,
    session: Annotated[AsyncSession, Depends(get_session)],
) -> ChildOut:
    changed = False
    if body.name is not None and body.name.strip() != child.name:
        child.name = body.name.strip()
        changed = True
    if body.birth_year is not None and body.birth_year != child.birth_year:
        child.birth_year = body.birth_year
        changed = True
    if body.avatar is not None:
        if body.avatar not in AVATARS:
            raise HTTPException(status_code=422, detail={
                "code": "BAD_AVATAR", "message": f"Avatar {sorted(AVATARS)} dan biri bo'lsin",
            })
        if body.avatar != child.avatar:
            child.avatar = body.avatar
            changed = True
    if changed:
        _bump_policy_version(child)
        await session.commit()
        await session.refresh(child)
    return _child_out(child)


@router.delete("/{child_id}", status_code=204)
async def delete_child(
    child: ChildDep,
    session: Annotated[AsyncSession, Depends(get_session)],
) -> None:
    child.deleted_at = datetime.now(UTC)
    await session.commit()
