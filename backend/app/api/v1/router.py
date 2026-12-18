"""API v1 umumiy routeri. Bosqichlar bilan to'ldiriladi."""

from fastapi import APIRouter

from app.api.v1.auth import router as auth_router
from app.api.v1.children import router as children_router
from app.api.v1.me import router as me_router

api_router = APIRouter()
api_router.include_router(auth_router)
api_router.include_router(children_router)
api_router.include_router(me_router)


@api_router.get("/ping")
async def ping() -> dict[str, str]:
    return {"status": "pong", "version": "v1"}
