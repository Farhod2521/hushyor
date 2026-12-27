"""Signallar ro'yxati (HUSHYOR.md §8.4)."""

from datetime import UTC, datetime
from typing import Annotated, Any, Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel
from sqlalchemy import func, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import CurrentUser
from app.db.session import get_session
from app.models.alert import Alert
from app.models.child import Child

router = APIRouter(prefix="/alerts", tags=["alerts"])

SESSION = Annotated[AsyncSession, Depends(get_session)]
PAGE = 50


class AlertOut(BaseModel):
    id: str
    child_id: str
    child_name: str
    type: str
    severity: str
    payload: dict[str, Any]
    occurred_at: datetime
    read: bool


class AlertsOut(BaseModel):
    items: list[AlertOut]
    # Keyingi sahifa uchun; null — boshqa signal yo'q.
    next_cursor: str | None


class UnreadOut(BaseModel):
    count: int


@router.get("", response_model=AlertsOut)
async def list_alerts(
    user: CurrentUser,
    session: SESSION,
    child_id: Annotated[str | None, Query()] = None,
    severity: Annotated[Literal["info", "important", "urgent"] | None, Query()] = None,
    cursor: Annotated[str | None, Query(max_length=36)] = None,
) -> AlertsOut:
    query = (
        select(Alert, Child.name)
        .join(Child, Child.id == Alert.child_id)
        .where(Alert.parent_id == user.id, Child.deleted_at.is_(None))
        .order_by(Alert.id.desc())
        .limit(PAGE + 1)
    )
    if child_id is not None:
        query = query.where(Alert.child_id == child_id)
    if severity is not None:
        query = query.where(Alert.severity == severity)
    if cursor is not None:
        query = query.where(Alert.id < cursor)
    rows = (await session.execute(query)).all()
    items = [
        AlertOut(
            id=a.id,
            child_id=a.child_id,
            child_name=name,
            type=a.type,
            severity=a.severity,
            payload=a.payload,
            occurred_at=a.occurred_at,
            read=a.read_at is not None,
        )
        for a, name in rows[:PAGE]
    ]
    return AlertsOut(items=items, next_cursor=items[-1].id if len(rows) > PAGE else None)


@router.get("/unread-count", response_model=UnreadOut)
async def unread(user: CurrentUser, session: SESSION) -> UnreadOut:
    count = await session.scalar(
        select(func.count())
        .select_from(Alert)
        .join(Child, Child.id == Alert.child_id)
        .where(
            Alert.parent_id == user.id, Alert.read_at.is_(None), Child.deleted_at.is_(None)
        )
    )
    return UnreadOut(count=count or 0)


@router.post("/read-all", status_code=204)
async def read_all(
    user: CurrentUser, session: SESSION, child_id: Annotated[str | None, Query()] = None
) -> None:
    query = update(Alert).where(Alert.parent_id == user.id, Alert.read_at.is_(None))
    if child_id is not None:
        query = query.where(Alert.child_id == child_id)
    await session.execute(query.values(read_at=datetime.now(UTC)))
    await session.commit()


@router.post("/{alert_id}/read", status_code=204)
async def read_one(alert_id: str, user: CurrentUser, session: SESSION) -> None:
    row = await session.get(Alert, alert_id)
    if row is None or row.parent_id != user.id:
        raise HTTPException(status_code=404, detail={
            "code": "ALERT_NOT_FOUND", "message": "Signal topilmadi",
        })
    row.read_at = row.read_at or datetime.now(UTC)
    await session.commit()
