"""JWT va refresh tokenlar (§6.5)."""

import secrets
from datetime import UTC, datetime, timedelta
from typing import Any

import jwt

from app.core.config import settings

ALGORITHM = "HS256"


def create_access_token(user_id: str) -> str:
    now = datetime.now(UTC)
    payload = {
        "sub": user_id,
        "typ": "access",
        "iat": now,
        "exp": now + timedelta(minutes=settings.jwt_access_ttl_min),
    }
    return jwt.encode(payload, settings.jwt_secret, algorithm=ALGORITHM)


def decode_access_token(token: str) -> dict[str, Any]:
    return jwt.decode(token, settings.jwt_secret, algorithms=[ALGORITHM])


def generate_refresh_token() -> str:
    return secrets.token_urlsafe(48)


def hash_token(token: str) -> str:
    """Refresh va device tokenlar bazada faqat SHA-256 xesh sifatida saqlanadi (§14.1)."""
    return hashlib_sha256(token)


def hashlib_sha256(value: str) -> str:
    import hashlib

    return hashlib.sha256(value.encode()).hexdigest()

def get_current_user_id(token: str) -> str:
    """Access token payloadidan user_id oladi. Xato bo'lsa jwt exceptions ko'tariladi."""
    payload = decode_access_token(token)
    if payload.get("typ") != "access":
        raise ValueError("not access token")
    return str(payload["sub"])
