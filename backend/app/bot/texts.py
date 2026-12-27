"""Bot matnlari: o'zbekcha va ruscha. Ikkala tilda kalitlar bir xil (test tekshiradi)."""

from datetime import UTC, datetime
from html import escape

LANGS = ("uz", "ru")

UZ = {
    # Kirish
    "start": (
        "👋 <b>Assalomu alaykum!</b>\n\nHushyor — farzandingiz telefonini "
        "nazorat qilishga yordam beradi. Davom etish uchun raqamingizni yuboring."
    ),
    "ask_phone": "📱 Raqamni yuborish",
    "wrong_contact": "Iltimos, pastdagi tugma orqali o'z raqamingizni yuboring.",
    "done": "✅ <b>Tayyor!</b> Hushyor ilovasiga qayting — siz tizimga kirdingiz.",
    "registered": "✅ <b>Raqamingiz saqlandi.</b>",
    "login_expired": "⌛ Kirish havolasi eskirgan. Ilovada tugmani qayta bosing.",
    "menu": "🏠 <b>Bosh menyu</b>\n\n{name}, nimani ko'ramiz?",
    "help": (
        "ℹ️ <b>Bot nima qila oladi</b>\n\n"
        "👨‍👩‍👧 <b>Farzandlarim</b> — holat, ilovalar, saytlar, qulflash\n"
        "📊 <b>Statistika</b> — bugun, kecha va 7 kun\n"
        "⏳ <b>So'rovlar</b> — farzand qo'shimcha vaqt so'rasa, shu yerga darhol keladi\n"
        "✍️ <b>Adminga yozish</b> — savol yoki taklif\n\n"
        "Farzand qo'shish va telefon ulash Hushyor ilovasida qilinadi."
    ),
    # Asosiy menyu
    "m_children": "Farzandlarim",
    "m_stats": "Statistika",
    "m_requests": "So'rovlar",
    "m_support": "Adminga yozish",
    "m_lang": "Til",
    "m_help": "Yordam",
    "m_admin": "Admin panel",
    "b_menu": "Bosh menyu",
    "menu_moved": "✨ <b>Menyu yangilandi</b> — tugmalar endi xabarning o'zida.",
    "lang_pick": "🌐 Tilni tanlang",
    "lang_set": "✅ Til: o'zbekcha",
    # Farzandlar
    "children": "👨‍👩‍👧 <b>Farzandlarim</b>",
    "no_children": (
        "👶 <b>Hali farzand qo'shilmagan.</b>\n\nHushyor ilovasini oching → "
        "“Farzand qo'shish” → farzandingiz telefonidagi kodni kiriting."
    ),
    "no_device": "📵 Telefon ulanmagan",
    "online": "🟢 Onlayn",
    "seen": "⚪️ {ago} oldin",
    "never_seen": "⚪️ Hali aloqaga chiqmagan",
    "guard_off": "⚠️ Hushyor himoyasi o'chiq — cheklovlar ishlamaydi",
    "usage_off": "⚠️ Statistika ruxsati berilmagan",
    "battery": "🔋 {level}%",
    "today_total": "⏱ Bugun: <b>{time}</b>{change}",
    "locked_until": "🔒 <b>{clock} gacha qulflangan</b>",
    "launches": "👆 Ilovalar {n} marta ochilgan",
    "top_apps": "<b>Eng ko'p ishlatilgan</b>",
    "no_usage": "Bu vaqtda ilova ishlatilmagan.",
    "b_stats": "Statistika",
    "b_apps": "Ilovalar",
    "b_sites": "Saytlar",
    "b_schedule": "Kun tartibi",
    "b_location": "Joylashuv",
    "b_lock": "Hozir qulflash",
    "b_unlock": "Qulfni ochish",
    "b_refresh": "Yangilash",
    "b_back": "⬅️ Orqaga",
    "b_all_children": "⬅️ Farzandlarim",
    # Statistika
    "stats_pick": "📊 <b>Bugungi statistika</b>",
    "day_today": "Bugun",
    "day_yesterday": "Kecha",
    "day_week": "7 kun",
    "stats_title": "📊 <b>{name}</b> · {period}",
    "total": "⏱ Jami: <b>{time}</b>{change}",
    "average": "📈 Kuniga o'rtacha: <b>{time}</b>",
    "by_category": "<b>Turlari</b>",
    "cat_social": "💬 Ijtimoiy tarmoq",
    "cat_games": "🎮 O'yinlar",
    "cat_video": "🎬 Video",
    "cat_education": "📚 Ta'lim",
    "cat_other": "📦 Boshqa",
    "days": "Du,Se,Ch,Pa,Ju,Sh,Ya",
    # Ilovalar
    "apps_title": "📱 <b>{name}</b> · ilovalar ({n})\n\nCheklash uchun ilovani tanlang.",
    "no_apps": "Ilovalar ro'yxati hali kelmagan. Farzand telefonida Hushyor ochilsin.",
    "app_title": "📱 <b>{app}</b> · {name}\n\n⏱ Bugun: <b>{time}</b>\n⚙️ Qoida: <b>{rule}</b>",
    "rule_allowed": "cheklovsiz",
    "rule_blocked": "butunlay bloklangan",
    "rule_limited": "kuniga {time}",
    "b_block": "⛔️ Bloklash",
    "b_allow": "Cheklovsiz",
    "saved": "✅ Saqlandi",
    # Saytlar
    "sites_title": "🌐 <b>{name}</b> · bugun ochilgan saytlar",
    "no_sites": "Bugun sayt ochilmagan.",
    "and_more": "…va yana {n} ta",
    # Joylashuv va signallar
    "loc_title": "📍 <b>{name}</b> · joylashuv",
    "loc_at": "🏠 <b>{place}</b>",
    "loc_unknown": "Belgilangan joylardan tashqarida",
    "loc_seen": "🕒 {ago} oldin aniqlangan",
    "loc_none": "Hali joylashuv kelmagan.",
    "loc_off": (
        "⚠️ Farzand telefonida joylashuvga ruxsat berilmagan. "
        "Hushyor'ni oching va “Har doim ruxsat berish”ni tanlang."
    ),
    "loc_visits": "<b>Bugun borgan joylari</b>",
    "loc_other": "Boshqa joy",
    "b_map": "Xaritada ko'rish",
    "al_place_enter": "📍 <b>{name}</b> yetib keldi: <b>{place}</b> ({clock})",
    "al_place_exit": "🚶 <b>{name}</b> chiqib ketdi: <b>{place}</b> ({clock})",
    "al_device_offline": (
        "📵 <b>{name}</b> telefoni bilan aloqa uzildi.\nOxirgi aloqa: {clock}. "
        "Telefon o'chgan, internetsiz qolgan yoki ilova to'xtatilgan bo'lishi mumkin."
    ),
    "al_protection_disabled": (
        "🚨 <b>{name}</b> telefonida himoya o'chirildi: <b>{component}</b>.\n"
        "Farzand telefonida Hushyor'ni ochib, qayta yoqing."
    ),
    "pr_accessibility": "Hushyor himoyasi (bloklash)",
    "pr_usage": "foydalanish statistikasi",
    "pr_location": "joylashuv",
    # Kun tartibi
    "schedule_title": (
        "🗓 <b>{name}</b> · kun tartibi\n\n"
        "Yoqish yoki o'chirish uchun bosing. Yangisi ilovada qo'shiladi."
    ),
    "no_schedules": "🗓 <b>{name}</b> · kun tartibi\n\nHali qo'shilmagan. Ilovada qo'shing.",
    # Qulflash
    "lock_pick": (
        "🔒 <b>{name}</b> telefonini qancha vaqtga qulflaymiz?\n\n"
        "Qo'ng'iroq, SMS va budilnik ochiq qoladi."
    ),
    "locked_ok": "🔒 Qulflandi. Telefon onlayn bo'lsa, yarim daqiqada ishga tushadi.",
    "unlocked_ok": "🔓 Qulf ochildi",
    # So'rovlar
    "request_new": (
        "⏳ <b>{name}</b> qo'shimcha vaqt so'rayapti\n\n"
        "📱 {app}\n⏱ <b>+{time}</b>"
    ),
    "request_phone": "Telefon",
    "requests": "⏳ <b>Javob kutayotgan so'rovlar: {n}</b>",
    "no_requests": "✨ Javob kutayotgan so'rov yo'q.\n\nFarzand vaqt so'rasa, shu yerga keladi.",
    "b_approve": "+{time}",
    "b_reject": "❌ Rad etish",
    "approved": "✅ <b>Ruxsat berildi: +{time}</b>",
    "rejected": "❌ <b>Rad etildi</b>",
    # Admin bilan yozishuv
    "support_on": (
        "✍️ <b>Adminga xabar</b>\n\nSavol yoki taklifingizni yozing. Rasm, video va "
        "ovozli xabar ham bo'ladi. Javob shu yerga keladi."
    ),
    "support_sent": "✅ Yuborildi. Javob shu yerga keladi. Yana yozishingiz mumkin.",
    "support_fail": "😕 Xabarni yetkazib bo'lmadi. Keyinroq urinib ko'ring.",
    "support_limit": "Juda ko'p xabar yubordingiz. Bir soatdan keyin urinib ko'ring.",
    "support_reply": "💬 <b>Admin javobi:</b>",
    "b_reply": "Javob yozish",
    "b_finish": "✖️ Tugatish",
    "finished": "👌 Yozishuv yopildi.",
    # Vaqt
    "h": "soat",
    "m": "daq",
    "d": "kun",
    # Xatolar
    "err_CHILD_NOT_FOUND": "Farzand topilmadi",
    "err_REQUEST_NOT_FOUND": "So'rov topilmadi",
    "err_REQUEST_EXPIRED": "So'rov muddati o'tgan (30 daqiqa)",
    "err_REQUEST_DECIDED": "Bu so'rovga javob berilgan",
    "err_NO_DEVICE": "Farzandga telefon ulanmagan",
    "err_APP_NOT_FOUND": "Ilova topilmadi",
    "err_SCHEDULE_NOT_FOUND": "Kun tartibi topilmadi",
    "err_PREMIUM_REQUIRED": "Bu imkoniyat Premium tarifda",
    "err_other": "Xatolik yuz berdi. Birozdan keyin urinib ko'ring.",
    # Admin panel (faqat admin ko'radi)
    "admin": (
        "🛠 <b>Admin panel</b>\n\n"
        "👥 Foydalanuvchilar: <b>{users}</b>\n"
        "   bugun +{users_today} · 7 kunda +{users_week}\n"
        "👶 Farzandlar: <b>{children}</b>\n"
        "📱 Ulangan telefonlar: <b>{devices}</b>\n"
        "   24 soatda aloqada: {devices_day}\n"
        "⏳ Bugungi vaqt so'rovlari: <b>{requests}</b>\n\n"
        "Foydalanuvchi xabariga javob berish uchun o'sha xabarga <b>reply</b> qiling."
    ),
    "b_broadcast": "Hammaga xabar",
    "broadcast_on": "📢 Hammaga yuboriladigan xabarni yozing (rasm yoki video ham bo'ladi).",
    "broadcast_check": "👆 Shu xabar <b>{n}</b> kishiga yuborilsinmi?",
    "b_send": "Yuborish",
    "b_cancel": "✖️ Bekor qilish",
    "canceled": "Bekor qilindi.",
    "broadcast_started": "📤 Yuborilmoqda…",
    "broadcast_done": "✅ Yetkazildi: <b>{ok}</b>\n🚫 Yetmadi: {fail}",
    "broadcast_old": "Bu xabar allaqachon yuborilgan yoki bekor qilingan",
    "reply_sent": "✅ Javob yetkazildi",
    "reply_fail": "🚫 Yetkazilmadi: foydalanuvchi botni to'xtatgan bo'lishi mumkin.",
}

RU = {
    "start": (
        "👋 <b>Здравствуйте!</b>\n\nHushyor помогает следить за телефоном ребёнка. "
        "Чтобы продолжить, отправьте свой номер."
    ),
    "ask_phone": "📱 Отправить номер",
    "wrong_contact": "Пожалуйста, отправьте свой номер кнопкой ниже.",
    "done": "✅ <b>Готово!</b> Вернитесь в приложение Hushyor — вы вошли.",
    "registered": "✅ <b>Номер сохранён.</b>",
    "login_expired": "⌛ Ссылка для входа устарела. Нажмите кнопку в приложении ещё раз.",
    "menu": "🏠 <b>Главное меню</b>\n\n{name}, что посмотрим?",
    "help": (
        "ℹ️ <b>Что умеет бот</b>\n\n"
        "👨‍👩‍👧 <b>Мои дети</b> — состояние, приложения, сайты, блокировка\n"
        "📊 <b>Статистика</b> — сегодня, вчера и 7 дней\n"
        "⏳ <b>Запросы</b> — если ребёнок попросит время, сообщение сразу придёт сюда\n"
        "✍️ <b>Написать админу</b> — вопрос или предложение\n\n"
        "Добавить ребёнка и подключить телефон можно в приложении Hushyor."
    ),
    "m_children": "Мои дети",
    "m_stats": "Статистика",
    "m_requests": "Запросы",
    "m_support": "Написать админу",
    "m_lang": "Язык",
    "m_help": "Помощь",
    "m_admin": "Админ-панель",
    "b_menu": "Главное меню",
    "menu_moved": "✨ <b>Меню обновилось</b> — кнопки теперь прямо в сообщении.",
    "lang_pick": "🌐 Выберите язык",
    "lang_set": "✅ Язык: русский",
    "children": "👨‍👩‍👧 <b>Мои дети</b>",
    "no_children": (
        "👶 <b>Дети ещё не добавлены.</b>\n\nОткройте приложение Hushyor → "
        "«Добавить ребёнка» → введите код с телефона ребёнка."
    ),
    "no_device": "📵 Телефон не подключён",
    "online": "🟢 Онлайн",
    "seen": "⚪️ {ago} назад",
    "never_seen": "⚪️ Ещё не выходил на связь",
    "guard_off": "⚠️ Защита Hushyor выключена — ограничения не работают",
    "usage_off": "⚠️ Нет разрешения на статистику",
    "battery": "🔋 {level}%",
    "today_total": "⏱ Сегодня: <b>{time}</b>{change}",
    "locked_until": "🔒 <b>Заблокирован до {clock}</b>",
    "launches": "👆 Запусков приложений: {n}",
    "top_apps": "<b>Чаще всего</b>",
    "no_usage": "За это время приложения не использовались.",
    "b_stats": "Статистика",
    "b_apps": "Приложения",
    "b_sites": "Сайты",
    "b_schedule": "Распорядок",
    "b_location": "Местоположение",
    "b_lock": "Заблокировать",
    "b_unlock": "Разблокировать",
    "b_refresh": "Обновить",
    "b_back": "⬅️ Назад",
    "b_all_children": "⬅️ Мои дети",
    "stats_pick": "📊 <b>Статистика за сегодня</b>",
    "day_today": "Сегодня",
    "day_yesterday": "Вчера",
    "day_week": "7 дней",
    "stats_title": "📊 <b>{name}</b> · {period}",
    "total": "⏱ Всего: <b>{time}</b>{change}",
    "average": "📈 В среднем за день: <b>{time}</b>",
    "by_category": "<b>Категории</b>",
    "cat_social": "💬 Соцсети",
    "cat_games": "🎮 Игры",
    "cat_video": "🎬 Видео",
    "cat_education": "📚 Учёба",
    "cat_other": "📦 Другое",
    "days": "Пн,Вт,Ср,Чт,Пт,Сб,Вс",
    "apps_title": "📱 <b>{name}</b> · приложения ({n})\n\nВыберите, что ограничить.",
    "no_apps": "Список приложений ещё не пришёл. Откройте Hushyor на телефоне ребёнка.",
    "app_title": "📱 <b>{app}</b> · {name}\n\n⏱ Сегодня: <b>{time}</b>\n⚙️ Правило: <b>{rule}</b>",
    "rule_allowed": "без ограничений",
    "rule_blocked": "полностью заблокировано",
    "rule_limited": "{time} в день",
    "b_block": "⛔️ Заблокировать",
    "b_allow": "Без ограничений",
    "saved": "✅ Сохранено",
    "sites_title": "🌐 <b>{name}</b> · сайты за сегодня",
    "no_sites": "Сегодня сайты не открывались.",
    "and_more": "…и ещё {n}",
    "loc_title": "📍 <b>{name}</b> · местоположение",
    "loc_at": "🏠 <b>{place}</b>",
    "loc_unknown": "Вне отмеченных мест",
    "loc_seen": "🕒 Определено {ago} назад",
    "loc_none": "Местоположение ещё не пришло.",
    "loc_off": (
        "⚠️ На телефоне ребёнка нет доступа к местоположению. "
        "Откройте Hushyor и выберите «Разрешить всегда»."
    ),
    "loc_visits": "<b>Где был сегодня</b>",
    "loc_other": "Другое место",
    "b_map": "Показать на карте",
    "al_place_enter": "📍 <b>{name}</b>: на месте — <b>{place}</b> ({clock})",
    "al_place_exit": "🚶 <b>{name}</b>: покинул(а) место — <b>{place}</b> ({clock})",
    "al_device_offline": (
        "📵 Нет связи с телефоном: <b>{name}</b>.\nПоследняя связь: {clock}. "
        "Возможно, телефон выключен, без интернета или приложение остановлено."
    ),
    "al_protection_disabled": (
        "🚨 <b>{name}</b>: на телефоне отключена защита — <b>{component}</b>.\n"
        "Откройте Hushyor на телефоне ребёнка и включите снова."
    ),
    "pr_accessibility": "защита Hushyor (блокировка)",
    "pr_usage": "статистика использования",
    "pr_location": "местоположение",
    "schedule_title": (
        "🗓 <b>{name}</b> · распорядок\n\n"
        "Нажмите, чтобы включить или выключить. Новый добавляется в приложении."
    ),
    "no_schedules": "🗓 <b>{name}</b> · распорядок\n\nПока пусто. Добавьте в приложении.",
    "lock_pick": (
        "🔒 На сколько заблокировать телефон (<b>{name}</b>)?\n\n"
        "Звонки, SMS и будильник останутся доступны."
    ),
    "locked_ok": "🔒 Заблокировано. Если телефон онлайн, сработает за полминуты.",
    "unlocked_ok": "🔓 Разблокировано",
    "request_new": "⏳ <b>{name}</b> просит дополнительное время\n\n📱 {app}\n⏱ <b>+{time}</b>",
    "request_phone": "Телефон",
    "requests": "⏳ <b>Запросов без ответа: {n}</b>",
    "no_requests": "✨ Запросов нет.\n\nЕсли ребёнок попросит время, сообщение придёт сюда.",
    "b_approve": "+{time}",
    "b_reject": "❌ Отклонить",
    "approved": "✅ <b>Разрешено: +{time}</b>",
    "rejected": "❌ <b>Отклонено</b>",
    "support_on": (
        "✍️ <b>Сообщение админу</b>\n\nНапишите вопрос или предложение. Можно фото, видео "
        "и голосовое. Ответ придёт сюда."
    ),
    "support_sent": "✅ Отправлено. Ответ придёт сюда. Можете написать ещё.",
    "support_fail": "😕 Не удалось доставить сообщение. Попробуйте позже.",
    "support_limit": "Слишком много сообщений. Попробуйте через час.",
    "support_reply": "💬 <b>Ответ админа:</b>",
    "b_reply": "Ответить",
    "b_finish": "✖️ Закончить",
    "finished": "👌 Переписка закрыта.",
    "h": "ч",
    "m": "мин",
    "d": "дн",
    "err_CHILD_NOT_FOUND": "Ребёнок не найден",
    "err_REQUEST_NOT_FOUND": "Запрос не найден",
    "err_REQUEST_EXPIRED": "Срок запроса истёк (30 минут)",
    "err_REQUEST_DECIDED": "На этот запрос уже ответили",
    "err_NO_DEVICE": "К ребёнку не подключён телефон",
    "err_APP_NOT_FOUND": "Приложение не найдено",
    "err_SCHEDULE_NOT_FOUND": "Распорядок не найден",
    "err_PREMIUM_REQUIRED": "Эта функция доступна в тарифе Premium",
    "err_other": "Произошла ошибка. Попробуйте чуть позже.",
    "admin": (
        "🛠 <b>Админ-панель</b>\n\n"
        "👥 Пользователи: <b>{users}</b>\n"
        "   сегодня +{users_today} · за 7 дней +{users_week}\n"
        "👶 Дети: <b>{children}</b>\n"
        "📱 Подключённые телефоны: <b>{devices}</b>\n"
        "   на связи за 24 часа: {devices_day}\n"
        "⏳ Запросов времени сегодня: <b>{requests}</b>\n\n"
        "Чтобы ответить пользователю, сделайте <b>reply</b> на его сообщение."
    ),
    "b_broadcast": "Рассылка",
    "broadcast_on": "📢 Напишите сообщение для всех (можно фото или видео).",
    "broadcast_check": "👆 Отправить это сообщение (<b>{n}</b> чел.)?",
    "b_send": "Отправить",
    "b_cancel": "✖️ Отмена",
    "canceled": "Отменено.",
    "broadcast_started": "📤 Отправляется…",
    "broadcast_done": "✅ Доставлено: <b>{ok}</b>\n🚫 Не доставлено: {fail}",
    "broadcast_old": "Это сообщение уже отправлено или отменено",
    "reply_sent": "✅ Ответ доставлен",
    "reply_fail": "🚫 Не доставлено: возможно, пользователь остановил бота.",
}

TEXTS = {"uz": UZ, "ru": RU}


class T:
    """Bir til matnlari. Qo'yiladigan qiymatlar HTML uchun xavfsiz qilinadi."""

    def __init__(self, lang: str) -> None:
        self.lang = lang if lang in TEXTS else "uz"
        self._d = TEXTS[self.lang]

    def __call__(self, key: str, **values: object) -> str:
        text = self._d[key]
        return text.format(**{k: escape(str(v)) for k, v in values.items()}) if values else text

    def error(self, code: str) -> str:
        return self._d.get(f"err_{code}", self._d["err_other"])

    def minutes(self, minutes: int) -> str:
        h, m = divmod(minutes, 60)
        parts = [f"{h} {self('h')}"] if h else []
        if m or not h:
            parts.append(f"{m} {self('m')}")
        return " ".join(parts)

    def seconds(self, seconds: int) -> str:
        return self.minutes(seconds // 60)

    def ago(self, at: datetime) -> str:
        minutes = max(1, int((datetime.now(UTC) - at).total_seconds() // 60))
        if minutes < 60:
            return f"{minutes} {self('m')}"
        if minutes < 60 * 24:
            return f"{minutes // 60} {self('h')}"
        return f"{minutes // (60 * 24)} {self('d')}"
