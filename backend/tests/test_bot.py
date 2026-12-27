"""Telegram bot: update'lar haqiqiy dispatcher'dan o'tadi, faqat Telegram API soxta."""

import asyncio
import string
from collections.abc import AsyncGenerator, AsyncIterator
from datetime import UTC, datetime
from itertools import count
from typing import Any

import pytest
from aiogram import Bot
from aiogram.client.default import DefaultBotProperties
from aiogram.client.session.base import BaseSession
from aiogram.exceptions import TelegramBadRequest, TelegramForbiddenError
from aiogram.methods import CopyMessage, SendMessage, TelegramMethod
from aiogram.types import Chat, InlineKeyboardMarkup, Message, MessageId, Update
from httpx import AsyncClient
from sqlalchemy import delete, select

from app.bot.handlers import requests as bot_requests
from app.bot.polling import create_dispatcher
from app.bot.texts import RU, UZ
from app.bot.ui import IconFallback
from app.core.config import settings
from app.db.redis import get_redis
from app.models.user import User
from app.services.bot_queue import pop_item
from app.services.controls import today_local
from app.services.login_store import LoginStore
from tests.test_controls import PKG, _ask, _policy, _setup
from tests.test_usage_flow import BASE

ADMIN = 990_000_001
_ids = count(1000)


class FakeTelegram(BaseSession):
    def __init__(self) -> None:
        super().__init__()
        self.calls: list[TelegramMethod[Any]] = []
        self.blocked: set[int] = set()
        self.reject_icons = False

    async def close(self) -> None: ...

    async def stream_content(self, *a: Any, **k: Any) -> AsyncGenerator[bytes, None]:
        yield b""

    async def make_request(self, bot: Bot, method: Any, timeout: Any = None) -> Any:  # noqa: ASYNC109
        if getattr(method, "chat_id", None) in self.blocked:
            raise TelegramForbiddenError(method=method, message="blocked")
        markup = getattr(method, "reply_markup", None)
        if self.reject_icons and "icon_custom_emoji_id='" in repr(markup):
            raise TelegramBadRequest(method=method, message="DOCUMENT_INVALID")
        self.calls.append(method)
        if isinstance(method, SendMessage):
            chat = Chat(id=method.chat_id, type="private")
            return Message(message_id=next(_ids), date=datetime.now(UTC), chat=chat)
        if isinstance(method, CopyMessage):
            return MessageId(message_id=next(_ids))
        return True


@pytest.fixture(scope="session")
def dispatcher() -> Any:
    return create_dispatcher()


class Phone:
    """Foydalanuvchining Telegram'i: yozadi, tugma bosadi, oxirgi javobni o'qiydi."""

    def __init__(self, dp: Any, bot: Bot, api: FakeTelegram, telegram_id: int) -> None:
        self.dp, self.bot, self.api, self.id = dp, bot, api, telegram_id
        self.lang = "uz"

    @property
    def _from(self) -> dict[str, Any]:
        return {"id": self.id, "is_bot": False, "first_name": "A<b>", "language_code": self.lang}

    def message(self, **extra: Any) -> dict[str, Any]:
        chat = {"id": self.id, "type": extra.pop("chat_type", "private")}
        return {
            "message_id": next(_ids), "date": 1, "chat": chat, "from": self._from, **extra,
        }

    async def _feed(self, **update: Any) -> list[Any]:
        self.api.calls.clear()
        data = {"update_id": next(_ids), **update}
        await self.dp.feed_update(self.bot, Update.model_validate(data))
        return list(self.api.calls)

    async def send(self, text: str, **extra: Any) -> list[Any]:
        if text.startswith("/"):
            size = len(text.split()[0])
            extra["entities"] = [{"type": "bot_command", "offset": 0, "length": size}]
        return await self._feed(message=self.message(text=text, **extra))

    async def press(self, data: str) -> list[Any]:
        query = {
            "id": "1", "from": self._from, "chat_instance": "1", "data": data,
            "message": self.message(text="x"),
        }
        return await self._feed(callback_query=query)


@pytest.fixture
async def phone(dispatcher: Any, user: User) -> AsyncIterator[Phone]:
    await get_redis().delete("bot:time_requests")
    api = FakeTelegram()
    bot = Bot("1:TEST", session=api, default=DefaultBotProperties(parse_mode="HTML"))
    yield Phone(dispatcher, bot, api, user.telegram_id)


def buttons(call: Any) -> dict[str, str]:
    markup = call.reply_markup
    assert isinstance(markup, InlineKeyboardMarkup)
    return {b.text: b.callback_data or "" for row in markup.inline_keyboard for b in row}


def data_for(call: Any, action: str) -> str:
    return next(d for d in buttons(call).values() if d.startswith(f"c:{action}:"))


def test_languages_have_same_keys_and_placeholders() -> None:
    def fields(text: str) -> set[str | None]:
        return {f[1] for f in string.Formatter().parse(text) if f[1]}

    assert UZ.keys() == RU.keys()
    for key in UZ:
        assert fields(UZ[key]) == fields(RU[key]), key


async def test_every_child_button_works(
    client: AsyncClient, auth: dict[str, str], phone: Phone
) -> None:
    """Bosh menyudan boshlab har bir tugmani bosadi: xato va uzun callback bo'lmasin."""
    cid, dev = await _setup(client, auth)
    await client.post(
        f"{BASE}/children/{cid}/schedules",
        json={"kind": "sleep", "title": "Uyqu <1>", "start": "22:00", "end": "07:00"},
        headers=auth,
    )
    usage = {
        "day": today_local().isoformat(),
        "items": [{"package_name": PKG, "foreground_seconds": 4500, "launches": 7}],
        "hours": [{"hour": 9, "package_name": PKG, "seconds": 3000}],
    }
    r = await client.post(f"{BASE}/device/usage", json=usage, headers=dev)
    assert r.status_code < 300, r.text

    [_, menu] = await phone.send("/start")
    queue, seen = list(buttons(menu).values()), set()
    [listing, _] = await phone.press("c:children::")
    assert "Ali" in listing.text and "1 soat 15 daq" in listing.text
    while queue:
        data = queue.pop()
        if data in seen:
            continue
        seen.add(data)
        assert len(data.encode()) <= 64
        calls = await phone.press(data)
        assert calls and not any(getattr(c, "show_alert", None) for c in calls), (data, calls)
        for call in calls:
            if isinstance(getattr(call, "reply_markup", None), InlineKeyboardMarkup):
                queue += buttons(call).values()
    actions = {d.split(":")[1] for d in seen}
    assert actions >= {
        "child", "children", "stats", "apps", "app", "rule", "sites", "sched", "schedset",
        "lockpick", "lock", "unlock", "menu", "statsall", "reqs", "support", "supportend",
        "langpick", "lang", "help", "loc",
    }


async def test_stats_text(client: AsyncClient, auth: dict[str, str], phone: Phone) -> None:
    cid, dev = await _setup(client, auth)
    usage = {
        "day": today_local().isoformat(),
        "items": [{"package_name": PKG, "foreground_seconds": 4500, "launches": 7}],
        "hours": [{"hour": 9, "package_name": PKG, "seconds": 3000}],
    }
    await client.post(f"{BASE}/device/usage", json=usage, headers=dev)
    [edit, _] = await phone.press(f"c:stats:{cid}:0")
    assert "1 soat 15 daq" in edit.text and "YouTube" in edit.text and "Video" in edit.text
    [edit, _] = await phone.press(f"c:stats:{cid}:7")
    assert "▰▰▰▰▰▰▰▰▰▰" in edit.text and "o'rtacha: <b>1 soat 15 daq" in edit.text
    [edit, _] = await phone.press(f"c:stats:{cid}:1")
    assert UZ["no_usage"] in edit.text


async def test_lock_and_limit_reach_device(
    client: AsyncClient, auth: dict[str, str], phone: Phone
) -> None:
    cid, dev = await _setup(client, auth)
    *_, card = await phone.press(f"c:lock:{cid}:30")
    assert "gacha qulflangan" in card.text
    policy = await _policy(client, dev)
    assert [o["kind"] for o in policy["overrides"]] == ["lock"]
    await phone.press(f"c:unlock:{cid}:")
    assert (await _policy(client, dev))["overrides"] == []

    [apps, _] = await phone.press(f"c:apps:{cid}:0")
    app = data_for(apps, "app")
    [edit, _] = await phone.press(app.replace("c:app:", "c:rule:") + ".60")
    assert "kuniga 1 soat" in edit.text
    rule = next(a for a in (await _policy(client, dev))["apps"] if a["package"] == PKG)
    assert rule["mode"] == "limited" and rule["daily_limit_minutes"] == 60


async def test_time_request_is_pushed_and_approved(
    client: AsyncClient, auth: dict[str, str], phone: Phone
) -> None:
    _, dev = await _setup(client, auth)
    asked = await _ask(client, dev)
    assert await pop_item(get_redis()) == asked["id"]
    await bot_requests.notify_parent(phone.bot, asked["id"])
    [note] = phone.api.calls
    assert note.chat_id == phone.id and "Ali" in note.text and "YouTube" in note.text

    approve = data_for(note, "ok")
    [edit, _] = await phone.press(approve)
    assert "Ruxsat berildi: +30 daq" in edit.text and edit.reply_markup is None
    overrides = (await _policy(client, dev))["overrides"]
    assert [(o["kind"], o["package"]) for o in overrides] == [("extra_time", PKG)]

    # Ikkinchi bosish qo'shimcha vaqt bermaydi.
    alert = (await phone.press(approve))[-1]
    assert alert.show_alert and alert.text == UZ["err_REQUEST_DECIDED"]
    assert len((await _policy(client, dev))["overrides"]) == 1
    # Hal qilingan so'rov haqida kechikkan xabar ketmaydi.
    phone.api.calls.clear()
    await bot_requests.notify_parent(phone.bot, asked["id"])
    assert phone.api.calls == []


async def test_notify_loop_survives_blocked_parent(
    client: AsyncClient, auth: dict[str, str], phone: Phone
) -> None:
    _, dev = await _setup(client, auth)
    phone.api.blocked.add(phone.id)
    task = asyncio.create_task(bot_requests.notify_loop(phone.bot))
    await _ask(client, dev)
    await asyncio.sleep(0.5)
    assert not task.done()
    task.cancel()


async def test_stranger_cannot_touch_child(
    client: AsyncClient, auth: dict[str, str], phone: Phone, user_premium: User
) -> None:
    cid, dev = await _setup(client, auth)
    asked = await _ask(client, dev)
    phone.id = user_premium.telegram_id
    pressed = [f"c:{do}:{cid}:{x}" for do, x in (
        ("child", ""), ("stats", "0"), ("stats", "7"), ("apps", "0"), ("sites", ""),
        ("sched", ""), ("lockpick", ""), ("lock", "60"), ("unlock", ""), ("rule", "abc.b"),
    )]
    for data in [*pressed, f"c:ok:{asked['id']}:30", f"c:no:{asked['id']}:"]:
        calls = await phone.press(data)
        assert calls[-1].show_alert, data
        assert not any("Ali" in (getattr(c, "text", "") or "") for c in calls), data
    assert (await _policy(client, dev))["overrides"] == []


async def test_new_user_registers_and_logs_in(phone: Phone, db: Any) -> None:
    phone.id, phone.lang = 880_000_001, "ru"
    token = await LoginStore(get_redis()).create_pending("nonce")
    try:
        [ask] = await phone.send(f"/start login_{token}")
        assert ask.reply_markup.keyboard[0][0].request_contact
        # Birovning kontakti o'tmaydi.
        other = {"phone_number": "+1", "first_name": "x", "user_id": 5}
        [wrong] = await phone._feed(message=phone.message(contact=other))
        assert wrong.text == RU["wrong_contact"]
        own = {"phone_number": "+998901112233", "first_name": "x", "user_id": phone.id}
        [done, menu] = await phone._feed(message=phone.message(contact=own))
        assert done.text == RU["done"] and done.reply_markup.remove_keyboard
        assert "A&lt;b&gt;" in menu.text and "c:children::" in buttons(menu).values()
        status = await LoginStore(get_redis()).get_status(token, "nonce")
        assert status is not None and status["status"] == "confirmed"

        # Ikkinchi kirishda raqam so'ralmaydi.
        token = await LoginStore(get_redis()).create_pending("nonce")
        [done, _] = await phone.send(f"/start login_{token}")
        assert done.text == RU["done"]
        [expired, _] = await phone.send("/start login_yoq")
        assert expired.text == RU["login_expired"]

        # Til almashadi va saqlanadi.
        await phone.press("c:lang::uz")
        [menu] = await phone.send("/start")
        assert "Bosh menyu" in menu.text
    finally:
        await db.execute(delete(User).where(User.telegram_id == phone.id))
        await db.commit()
        await get_redis().delete(f"bot:lang:{phone.id}", f"bot:inline_menu:{phone.id}")


async def test_support_chat_both_ways(
    phone: Phone, monkeypatch: pytest.MonkeyPatch
) -> None:
    user_id = phone.id
    await get_redis().delete(f"bot:support_rate:{user_id}")
    monkeypatch.setattr(settings, "telegram_admin_ids", "")
    await phone.press("c:support::")
    [failed] = await phone.send("salom")
    assert failed.text == UZ["support_fail"]

    monkeypatch.setattr(settings, "telegram_admin_ids", f"{ADMIN}, 5")
    phone.api.blocked.add(5)
    head, copy, sent = await phone.send("Savolim bor")
    assert head.chat_id == copy.chat_id == ADMIN and str(user_id) in head.text
    assert sent.text == UZ["support_sent"]

    # Istalgan menyu tugmasi yozishuvni yopadi: keyingi matn adminga ketmaydi.
    await phone.press("c:children::")
    other = await phone.send("oddiy matn")
    assert {c.chat_id for c in other} == {user_id} and "Bosh menyu" in other[-1].text

    # Admin reply qiladi — javob foydalanuvchiga boradi.
    head_id = [k async for k in get_redis().scan_iter(match=f"bot:support:{ADMIN}:*")][0]
    phone.id = ADMIN
    reply_to = phone.message(text="x") | {"message_id": int(head_id.rsplit(":", 1)[1])}
    title, answer, ok = await phone.send("Javob", reply_to_message=reply_to)
    assert title.chat_id == answer.chat_id == user_id
    assert ok.text == UZ["reply_sent"]
    async for key in get_redis().scan_iter(match="bot:support:*"):
        await get_redis().delete(key)


async def test_admin_panel_and_broadcast(
    phone: Phone, db: Any, monkeypatch: pytest.MonkeyPatch
) -> None:
    # Oddiy foydalanuvchi panelni ocholmaydi.
    denied = await phone.send("/admin")
    assert "c:admin::" not in buttons(denied[-1]).values()
    assert [type(c).__name__ for c in await phone.press("c:bcast::")] == ["AnswerCallbackQuery"]

    monkeypatch.setattr(settings, "telegram_admin_ids", str(ADMIN))
    db.add_all([User(id=f"bot-test-{i}", telegram_id=ADMIN + i, plan="free") for i in range(3)])
    await db.commit()
    try:
        expected = set(await db.scalars(select(User.telegram_id).where(User.telegram_id > 0)))
        phone.id = ADMIN
        [panel] = await phone.send("/admin")
        assert "Foydalanuvchilar" in panel.text
        await phone.press("c:bcast::")
        [check] = await phone.send("Yangilik!")
        assert f"<b>{len(expected)}</b>" in check.text
        phone.api.blocked.add(ADMIN + 2)
        send = data_for(check, "bsend")
        await phone.press(send)
        await asyncio.sleep(0.4 + 0.06 * len(expected))
        got = {c.chat_id for c in phone.api.calls if isinstance(c, CopyMessage)}
        assert got == expected - {ADMIN + 2}
        assert "Yetmadi: 1" in phone.api.calls[-1].text
        # Ikkinchi bosish qayta yubormaydi.
        assert (await phone.press(send))[-1].show_alert
    finally:
        await db.execute(delete(User).where(User.id.like("bot-test-%")))
        await db.commit()


async def test_group_chat_is_ignored(phone: Phone) -> None:
    assert await phone.send("/children", chat_type="group") == []


async def test_menu_shows_pending_requests_and_removes_old_keyboard(
    client: AsyncClient, auth: dict[str, str], phone: Phone
) -> None:
    _, dev = await _setup(client, auth)
    await _ask(client, dev)
    # Eski pastki klaviaturaning tugmasi: klaviatura olinadi, inline menyu chiqadi.
    [moved, menu] = await phone.send("📊 Statistika")
    assert moved.reply_markup.remove_keyboard
    assert "So'rovlar (1)" in buttons(menu)
    # Keyingi safar faqat menyu.
    assert len(await phone.send("/start")) == 1
    [title, _, request] = await phone.press("c:reqs::")
    assert "1" in title.text and "YouTube" in request.text


async def test_menu_survives_rejected_icons(phone: Phone) -> None:
    phone.bot.session.middleware(IconFallback())
    phone.api.reject_icons = True
    menu = (await phone.send("/start"))[-1]
    assert menu.reply_markup.inline_keyboard[0][0].icon_custom_emoji_id is None
    assert "Farzandlarim" in buttons(menu)


async def test_location_screen_and_alert_message(
    client: AsyncClient, auth: dict[str, str], phone: Phone
) -> None:
    cid, dev = await _setup(client, auth)
    place = {"name": "Maktab <1>", "kind": "school", "lat": 41.3, "lon": 69.2}
    r = await client.post(f"{BASE}/children/{cid}/places", json=place, headers=auth)
    assert r.status_code == 201
    now = datetime.now(UTC).isoformat()
    points = [{"recorded_at": now, "lat": 41.3, "lon": 69.2, "accuracy_m": 9}]
    r = await client.post(f"{BASE}/device/locations", json={"points": points}, headers=dev)
    assert r.status_code == 204

    item = await pop_item(get_redis())
    assert item is not None
    await bot_requests.notify_alert(phone.bot, item.removeprefix("alert:"))
    sent = phone.api.calls[-1]
    assert sent.chat_id == phone.id
    assert "Ali" in sent.text
    assert "Maktab &lt;1&gt;" in sent.text

    card = (await phone.press(data_for(sent, "child")))[0]
    screen = (await phone.press(data_for(card, "loc")))[0]
    assert "Maktab &lt;1&gt;" in screen.text
    pin = (await phone.press(data_for(screen, "locmap")))[0]
    assert (pin.latitude, pin.longitude) == (41.3, 69.2)
