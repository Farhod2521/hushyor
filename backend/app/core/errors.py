"""Xatolar formati (§6.3):

{ "error": { "code": "PAIRING_CODE_EXPIRED", "message": "...", "details": {} } }
"""

from typing import Any

from fastapi import Request
from fastapi.responses import JSONResponse

from app.core.logging import get_logger

logger = get_logger(__name__)


class AppError(Exception):
    def __init__(
        self, code: str, http_status: int, message: str = "", details: dict[str, Any] | None = None
    ) -> None:
        super().__init__(code)
        self.code = code
        self.http_status = http_status
        self.message = message or code
        self.details = details or {}

    def to_response(self) -> JSONResponse:
        return JSONResponse(
            status_code=self.http_status,
            content={
                "error": {"code": self.code, "message": self.message, "details": self.details}
            },
        )


async def app_error_handler(request: Request, exc: AppError) -> JSONResponse:
    return exc.to_response()


async def unhandled_error_handler(request: Request, exc: Exception) -> JSONResponse:
    logger.error("unhandled_error", path=request.url.path, error=str(exc), exc_info=exc)
    return JSONResponse(
        status_code=500,
        content={"error": {"code": "INTERNAL_ERROR", "message": "Ichki xatolik", "details": {}}},
    )
