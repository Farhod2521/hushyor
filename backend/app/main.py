"""Hushyor backend — asosiy ilova fabrikasi."""

from fastapi import FastAPI
from fastapi.responses import JSONResponse

from app.core.config import settings
from app.core.logging import configure_logging


def create_app() -> FastAPI:
    configure_logging()

    app = FastAPI(
        title="Hushyor API",
        version="0.1.0",
        docs_url="/docs" if settings.app_env != "prod" else None,
        redoc_url=None,
        openapi_url="/openapi.json" if settings.app_env != "prod" else None,
    )

    from app.core.errors import AppError, app_error_handler, unhandled_error_handler

    # Starlette handler imzosi kengroq (Exception); FastAPI ham shu tarzda ro'yxatdan o'tkazadi
    app.add_exception_handler(AppError, app_error_handler)  # type: ignore[arg-type]
    app.add_exception_handler(Exception, unhandled_error_handler)

    @app.get("/health")
    async def health() -> dict[str, str]:
        return {"status": "ok"}

    @app.get("/ready")
    async def ready() -> JSONResponse:
        # M0'da faqat ilova tirikligi tekshiriladi; db/redis tekshiruvi M1'da qo'shiladi.
        return JSONResponse({"status": "ready"})

    from app.api.v1.router import api_router

    app.include_router(api_router, prefix="/api/v1")

    return app


# uvicorn app.main:app uchun module-level obyekt
app = create_app()
