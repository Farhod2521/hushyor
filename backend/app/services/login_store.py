"""Telegram login tokenlari — Redis'da saqlanadi (HUSHYOR.md §9).

login:{token} = {"nonce_hash": sha256, "status": "pending"|"confirmed",
                 "user_id": int, "telegram_id": int}
TTL 300 sekund. client_nonce faqat ilovada saqlanadi, Redis'da xeshi turadi.
"""

import hashlib
import json
import secrets
from typing import Any

from redis.asyncio import Redis

LOGIN_TTL_SECONDS = 300


def _key(login_token: str) -> str:
    return f"login:{login_token}"


def hash_nonce(nonce: str) -> str:
    return hashlib.sha256(nonce.encode()).hexdigest()


def generate_login_token() -> str:
    return secrets.token_urlsafe(24)


class LoginStore:
    def __init__(self, redis: Redis) -> None:
        self._redis = redis

    async def create_pending(self, client_nonce: str) -> str:
        """Yangi login token yaratadi. client_nonce faqat xesh holatida saqlanadi."""
        login_token = generate_login_token()
        payload: dict[str, Any] = {
            "nonce_hash": hash_nonce(client_nonce),
            "status": "pending",
        }
        await self._redis.set(
            _key(login_token), json.dumps(payload), ex=LOGIN_TTL_SECONDS
        )
        return login_token

    async def mark_pending_token(self, login_token: str, telegram_id: int) -> bool:
        """Bot /start login_<token> qabul qilganda telegram_id'ni yozadi."""
        raw = await self._redis.get(_key(login_token))
        if raw is None:
            return False
        data = json.loads(raw)
        if data.get("status") != "pending":
            return False
        data["telegram_id"] = telegram_id
        ttl = await self._redis.ttl(_key(login_token))
        if ttl <= 0:
            return False
        await self._redis.set(
            _key(login_token), json.dumps(data), ex=ttl
        )
        return True

    async def confirm_pending_for(self, telegram_id: int, user_id: str) -> bool:
        """Shu telegram_id'ga ochilgan pending tokeni tasdiqlaydi (§9)."""
        # Bir foydalanuvchida bir nechta urinish bo'lishi mumkin; barchasini skan qilamiz.
        # Login tokenlar qisqa TTL'li, soni kam — SCAN xavfsiz.
        cursor = 0
        while True:
            cursor, keys = await self._redis.scan(
                cursor=cursor, match="login:*", count=50
            )
            for key in keys:
                raw = await self._redis.get(key)
                if raw is None:
                    continue
                data = json.loads(raw)
                if (
                    data.get("status") == "pending"
                    and data.get("telegram_id") == telegram_id
                ):
                    data["status"] = "confirmed"
                    data["user_id"] = user_id
                    ttl = await self._redis.ttl(key)
                    if ttl > 0:
                        await self._redis.set(key, json.dumps(data), ex=ttl)
                        return True
            if cursor == 0:
                return False

    async def confirm(self, login_token: str, user_id: str) -> bool:
        """To'g'ridan-to'g'ri token bo'yicha tasdiqlash (testlar uchun)."""
        raw = await self._redis.get(_key(login_token))
        if raw is None:
            return False
        data = json.loads(raw)
        if data.get("status") != "pending":
            return False
        data["status"] = "confirmed"
        data["user_id"] = user_id
        await self._redis.set(
            _key(login_token), json.dumps(data), ex=LOGIN_TTL_SECONDS
        )
        return True

    async def get_status(
        self, login_token: str, client_nonce: str
    ) -> dict[str, Any] | None:
        """Holatini qaytaradi. Nonce mos kelmasa None (§9: 404)."""
        raw = await self._redis.get(_key(login_token))
        if raw is None:
            return None
        data: dict[str, Any] = json.loads(raw)
        if data.get("nonce_hash") != hash_nonce(client_nonce):
            return None
        return data

    async def delete(self, login_token: str) -> None:
        await self._redis.delete(_key(login_token))
