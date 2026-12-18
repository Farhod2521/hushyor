"""PairingCode — Redis store: 6 xonali ulash kodi (HUSHYOR.md §10)."""

import secrets
from typing import Any

from redis.asyncio import Redis

PAIR_TTL_SECONDS = 600
MAX_ATTEMPTS = 5
IP_RATE_LIMIT = 5
IP_RATE_WINDOW = 60


class PairingStore:
    def __init__(self, redis: Redis) -> None:
        self._redis = redis

    @staticmethod
    def _key(code: str) -> str:
        return f"pair:{code}"

    @staticmethod
    def _ip_key(ip: str) -> str:
        return f"pair_ip:{ip}"

    async def create(self, child_id: str) -> str:
        """Yangi 6 xonali kod. Faol shu kod bo'lsa qayta urinadi."""
        while True:
            code = str(secrets.randbelow(10**6)).zfill(6)
            created = await self._redis.set(
                self._key(code), child_id, ex=PAIR_TTL_SECONDS, nx=True
            )
            if created:
                await self._redis.delete(f"pair_attempts:{code}")
                return code

    async def child_id_for(self, code: str) -> str | None:
        value = await self._redis.get(self._key(code))
        return value.decode() if isinstance(value, bytes) else value

    async def consume(self, code: str) -> str | None:
        """Bir martalik: kod to'g'ri bo'lsa o'chiriladi."""
        value = await self._redis.getdel(self._key(code))
        if value is None:
            return None
        await self._redis.delete(f"pair_attempts:{code}")
        return value.decode() if isinstance(value, bytes) else value

    async def register_failed_attempt(self, code: str) -> bool:
        """Noto'g'ri urinish. 5 ta bo'lsa kod bekor qilinadi. True = kod o'chirildi."""
        count = await self._redis.incr(f"pair_attempts:{code}")
        await self._redis.expire(f"pair_attempts:{code}", PAIR_TTL_SECONDS)
        if count >= MAX_ATTEMPTS:
            await self._redis.delete(self._key(code))
            return True
        return False

    async def ip_allowed(self, ip: str) -> bool:
        """Bir IP'dan daqiqasiga 5 ta urinish."""
        count = await self._redis.incr(self._ip_key(ip))
        if count == 1:
            await self._redis.expire(self._ip_key(ip), IP_RATE_WINDOW)
        return count <= IP_RATE_LIMIT

    async def status_for(self, child_id: str) -> dict[str, Any] | None:
        """Farzand uchun faol kod holati (ota-ona polling uchun)."""
        # Faqat 6 xonali kodlar saqlanadi; SCAN bilan topamiz (kodlar soni kam).
        cursor = 0
        while True:
            cursor, keys = await self._redis.scan(cursor=cursor, match="pair:??????", count=100)
            for key in keys:
                value = await self._redis.get(key)
                if value is None:
                    continue
                if (value.decode() if isinstance(value, bytes) else value) == child_id:
                    code = key.decode() if isinstance(key, bytes) else key
                    code = code.removeprefix("pair:")
                    ttl = await self._redis.ttl(key)
                    return {"code": code, "expires_in": max(ttl, 0)}
            if cursor == 0:
                return None
