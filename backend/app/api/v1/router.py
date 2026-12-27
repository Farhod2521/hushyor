"""API v1 umumiy routeri. Bosqichlar bilan to'ldiriladi."""

from fastapi import APIRouter

from app.api.v1.alerts import router as alerts_router
from app.api.v1.auth import router as auth_router
from app.api.v1.child_data import router as child_data_router
from app.api.v1.children import router as children_router
from app.api.v1.controls import router as controls_router
from app.api.v1.device import router as device_router
from app.api.v1.link import router as link_router
from app.api.v1.locations import router as locations_router
from app.api.v1.me import router as me_router
from app.api.v1.pairing import router as pairing_router

api_router = APIRouter()
api_router.include_router(auth_router)
api_router.include_router(children_router)
api_router.include_router(me_router)
api_router.include_router(pairing_router)
api_router.include_router(child_data_router)
api_router.include_router(controls_router)
api_router.include_router(device_router)
api_router.include_router(link_router)
api_router.include_router(locations_router)
api_router.include_router(alerts_router)


@api_router.get("/ping")
async def ping() -> dict[str, str]:
    return {"status": "pong", "version": "v1"}
