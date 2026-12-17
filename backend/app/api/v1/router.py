"""API v1 umumiy routeri. Bosqichlar bilan to'ldiriladi."""

from fastapi import APIRouter

api_router = APIRouter()


@api_router.get("/ping")
async def ping() -> dict[str, str]:
    return {"status": "pong", "version": "v1"}
