# HUSHYOR — loyiha topshirig'i (master spec)

> **Bu fayl kim uchun:** loyihani noldan quradigan AI agent (Claude Code) yoki dasturchi uchun.
> Faylni boshidan oxirigacha o'qib chiq. Keyin **§16 "Ishni boshlash tartibi"** bo'yicha ishni boshla.
> Bu yerda yozilgan qarorlar (§2) yakuniy. Ularni qayta muhokama qilma. Bu faylda javobi yo'q savol chiqsa,
> eng oddiy va xavfsiz variantni tanla va uni `docs/DECISIONS.md` ga yozib qo'y.

---

## 0. Mundarija

1. Mahsulot haqida
2. Asosiy qarorlar (o'zgarmaydi)
3. MVP funksiyalari va chegaralari
4. Arxitektura
5. Repozitoriy tuzilmasi
6. Backend (FastAPI)
7. Ma'lumotlar bazasi (PostgreSQL)
8. API (v1)
9. Telegram orqali kirish
10. Farzand qurilmasini ulash
11. Android native qatlami (farzand ilovasi)
12. Mobil ilova (Flutter)
13. Dizayn tizimi va ekranlar
14. Xavfsizlik, maxfiylik, Google Play talablari
15. Docker, muhit o'zgaruvchilari, CI
16. Ishni boshlash tartibi va bosqichlar (milestones)
17. Keyingi bosqichlar (Phase 2–3)
18. Kod sifati qoidalari

---

## 1. Mahsulot haqida

**Hushyor** — Android uchun ota-ona nazorati ilovasi. Nomi o'zbekcha "hushyor" so'zidan olingan: ziyrak, ogoh, aqli joyida.
Shiori: **"Ongingiz o'zingizda qolsin"**.

Ota-ona farzandining telefonini o'z telefonidan boshqaradi:

- ilovalarni bloklaydi va kunlik limit qo'yadi (Instagram, TikTok, YouTube, o'yinlar…);
- kun tartibi o'rnatadi: uyqu va dars vaqtida telefon cheklanadi;
- farzand **porno** yoki **qimor/bukmeker** (1xBet, Mostbet…) saytiga kirmoqchi bo'lsa, sayt bloklanadi va ota-onaga **xabar** boradi;
- farzand qimor ilovasini o'rnatsa, ota-onaga xabar boradi va ilova avtomatik bloklanadi;
- farzand **qayerdaligini** ko'radi. **Borgan joylari tarixi saqlanadi**, "Maktab" va "Uy" kabi joylarga kirib-chiqqani haqida xabar keladi;
- farzand ilovani o'chirishga yoki himoyani o'chirishga urinsa, ota-onaga xabar boradi.

**Foydalanuvchilar:** 35–60 yoshli ota-onalar (texnikadan uzoq bo'lishi mumkin) va ularning 6–17 yoshli farzandlari.
Shu sababli interfeys juda sodda bo'lishi kerak: katta matn, katta tugmalar, har ekranda bitta asosiy harakat. Shu bilan birga zamonaviy va premium ko'rinishi shart.

**Bozor:** O'zbekiston. Interfeys tili o'zbekcha (lotin) birinchi, keyin ruscha.

**Qilinmaydigan narsalar (MVP'da ham, keyin ham):**
- qo'ng'iroqlar tarixi (kim bilan, necha daqiqa). Google Play `READ_CALL_LOG` ruxsatini ota-ona nazorati uchun bermaydi;
- SMS o'qish;
- yashirin (ko'rinmas) rejim, ikonkani yashirish, josuslik.

---

## 2. Asosiy qarorlar (o'zgarmaydi)

| # | Qaror | Sababi |
|---|---|---|
| D1 | Faqat **Android** (minSdk 26, targetSdk — eng so'nggi barqaror) | iOS ilovalarni bloklash va kuzatish imkoniyatlarini juda cheklaydi |
| D2 | Mobil ilova **Flutter** (stable), **bitta loyiha, ikkita flavor**: `parent` va `child` | Kod umumiy, lekin Google Play'da ikkita alohida ilova bo'ladi. Ota-ona ilovasida maxsus ruxsatlar yo'q, shuning uchun do'kon tekshiruvidan oson o'tadi |
| D3 | Application ID: `parent` → `uz.hushyor.app` ("Hushyor"), `child` → `uz.hushyor.kids` ("Hushyor Kids") | — |
| D4 | Backend **FastAPI** (Python 3.12), **PostgreSQL 16**, **Redis 7**, hammasi **Docker Compose** bilan ko'tariladi | Foydalanuvchi talabi |
| D5 | Ota-ona **faqat Telegram orqali** ro'yxatdan o'tadi va kiradi (Telegram bot deep-link, §9). Parol ham, SMS ham yo'q | Foydalanuvchi talabi. O'zbekistonda hamma Telegram'da |
| D6 | Farzand Telegram bilan kirmaydi. Farzand qurilmasi ota-ona bergan **6 xonali kod yoki QR** orqali ulanadi (§10) | Bolada Telegram bo'lmasligi mumkin. Shu tarzda ulanishni faqat ota-ona boshqaradi |
| D7 | Qoidalarni **native Kotlin qismi qurilmaning o'zida** bajaradi (Flutter ishlamay turganda ham). Flutter faqat UI va sozlash uchun | Fon xizmatlari ishonchli ishlashi kerak |
| D8 | Saytlarni bloklash **mahalliy VpnService (faqat DNS)** orqali amalga oshiriladi. Trafik serverga yuborilmaydi | Google Play'da "Parental control" sifatida ruxsat etilgan. Batareyani kam sarflaydi |
| D9 | Push xabarlar **Firebase Cloud Messaging (HTTP v1)** orqali | — |
| D10 | Barcha vaqtlar bazada **UTC** da saqlanadi. Ekranda **Asia/Tashkent** vaqtida ko'rsatiladi | — |
| D11 | Telegram yozishmalarini AI bilan tahlil qilish (§17) **MVP'ga kirmaydi**, bu Phase 2. Arxitektura unga tayyor bo'lishi kerak | MVP tezroq chiqishi uchun |
| D12 | To'lov va Premium — Phase 2. MVP'da barcha funksiyalar ochiq, lekin `entitlements` qatlami hozirdan yoziladi | Keyin to'lov oson ulanishi uchun |
| D13 | Shrift ilovaga qo'shilsa, faqat ochiq litsenziyali bo'lsin (Inter — OFL, Satoshi — Fontshare FFL). **Apple shriftlari (SF Pro) qat'iyan ishlatilmaydi** | Avvalgi loyihada App Store aynan shu sababli ogohlantirish bergan |

---

## 3. MVP funksiyalari va chegaralari

### 3.1 Ota-ona ilovasi (`parent`)
1. Telegram orqali kirish (§9)
2. Farzand profillari: qo'shish, tahrirlash, o'chirish (ism, tug'ilgan yil, avatar)
3. Farzand qurilmasini ulash: 6 xonali kod va QR (§10)
4. **Bosh sahifa**:
   - farzandni tanlash;
   - bugungi ekran vaqti va limit;
   - eng ko'p ishlatilgan ilovalar;
   - yangi signallar soni;
   - himoya holati;
   - "Telefonni hozir qulflash" tugmasi.
5. **Signallar** (ogohlantirishlar):
   - ro'yxat, darajalar bo'yicha filtr;
   - "o'qildi" belgisi;
   - farzandning "+vaqt" so'rovlarini tasdiqlash yoki rad etish.
6. **Ilovalar**:
   - farzand telefonidagi ilovalar ro'yxati;
   - har biriga qoida: `Ruxsat` / `Bloklangan` / `Limit` (kunlik daqiqa, hafta kunlari).
7. **Kun tartibi**:
   - uyqu, dars, oila va boshqa vaqtlar (boshlanish va tugash vaqti, hafta kunlari);
   - bu vaqtlarda faqat ruxsat etilgan ilovalar (telefon, SMS) ishlaydi.
8. **Sayt filtri**:
   - "Kattalar uchun kontent" va "Qimor/bukmeker" toifalari (yoqish/o'chirish);
   - qo'shimcha bloklanadigan va ruxsat etilgan domenlar;
   - SafeSearch'ni majburiy qilish.
9. **Joylashuv**:
   - xaritada hozirgi joy;
   - kun bo'yicha **harakat tarixi**: chiziq va "borgan joylari" ro'yxati;
   - "Joylar" (geofence: Uy, Maktab…): kirib-chiqqanda xabar.
10. **Himoya holati**:
    - qaysi ruxsatlar yoqilgan;
    - oxirgi aloqa vaqti;
    - ota-ona PIN kodi;
    - "Qurilmani uzish".
11. Sozlamalar: profil, til, bildirishnomalar, chiqish, hisobni o'chirish.

### 3.2 Farzand ilovasi (`child`)
1. Ulash: ota-ona bergan kodni kiritish yoki QR'ni skanerlash
2. Oshkor qilish va rozilik ekrani (§14.2). Majburiy, o'tkazib bo'lmaydi
3. Ruxsatlar ustasi (wizard), qadam-baqadam:
   - Accessibility;
   - Usage access;
   - VPN;
   - joylashuv (har doim);
   - bildirishnomalar;
   - batareya cheklovini o'chirish;
   - qurilma administratori;
   - Xiaomi, Oppo, Vivo va boshqalar uchun "Avtozapusk" yo'riqnomasi.
4. Farzand bosh sahifasi:
   - bugun qolgan vaqt;
   - ilovalar bo'yicha qolgan limit;
   - "Ko'proq vaqt so'rash" tugmasi.
5. **Bloklash ekranlari** (overlay):
   - "Vaqt tugadi";
   - "Bu ilova bloklangan";
   - "Uyqu vaqti";
   - "Bu sayt bloklandi";
   - "Telefon qulflangan".
6. **Ota-ona PIN oynasi**: sozlamalarda Hushyor sahifasini, Accessibility, VPN yoki qurilma administratori sozlamalarini ochishga urinilganda chiqadi.
7. Fonda ishlaydigan qismlar:
   - heartbeat;
   - joylashuv;
   - foydalanish statistikasi;
   - hodisalarni yuborish;
   - qoidalarni sinxronlash.

### 3.3 MVP'da **yo'q**
- "Men uchun" rejimi (o'zini cheklash) — Phase 3. Rejim tanlash ekranida **"Tez kunda"** belgisi bilan ko'rsatiladi
- Telegram AI signallari — Phase 2
- To'lov va Premium — Phase 2
- Qo'ng'iroq va SMS tarixi — hech qachon
- iOS — rejada yo'q

---

## 4. Arxitektura

```
┌──────────────────────┐        HTTPS/JSON         ┌─────────────────────────────┐
│  Hushyor (parent)    │ ───────────────────────▶  │          FastAPI            │
│  Flutter UI          │ ◀───── FCM push ───────── │  api  ─┬─ PostgreSQL 16     │
└──────────────────────┘                           │        ├─ Redis 7           │
                                                   │  worker (arq): cron/jobs    │
┌──────────────────────┐        HTTPS/JSON         │  Telegram bot (webhook)     │
│  Hushyor Kids (child)│ ───────────────────────▶  │  FCM sender                 │
│  Flutter UI (setup)  │ ◀───── FCM data ───────── └─────────────────────────────┘
│  ───────────────     │                                   ▲
│  Kotlin native guard │  (Accessibility, VpnService,      │ /start login_<token>
│  (doim ishlaydi)     │   DeviceAdmin, Location, Usage)   │
└──────────────────────┘                           ┌───────┴──────┐
                                                   │ Telegram Bot │
                                                   └──────────────┘
```

**Asosiy oqimlar:**
- **Qoidalar (policy):** ota-ona qoidani o'zgartiradi → backend farzandning `policy_version` raqamini oshiradi → farzand qurilmasiga FCM orqali `{"type":"policy_updated"}` ma'lumot xabari boradi → native qism `GET /device/policy` ni chaqiradi → yangi qoidani saqlaydi va darhol qo'llaydi. Push kelmay qolsa, zaxira sifatida har 15 daqiqada WorkManager sinxronlaydi.
- **Hodisalar:** native qism hodisani (sayt bloklandi, himoya o'chdi…) qurilmadagi Room navbatiga yozadi → `UploadWorker` ularni `POST /device/events` ga to'plab yuboradi → backend ularni `alerts` jadvaliga aylantiradi (takrorlarni birlashtirib) → ota-onaga FCM push yuboradi.
- **Joylashuv:** native qism nuqtalarni Room'ga yozadi va har 5 daqiqada `POST /device/locations` ga to'plab yuboradi.
- **Heartbeat:** har 15 daqiqada `POST /device/heartbeat` yuboriladi. Worker har 5 daqiqada qaysi qurilmalar `DEVICE_OFFLINE_MINUTES` dan beri jim ekanini tekshiradi va ota-onaga "aloqa uzildi" signalini yuboradi.

---

## 5. Repozitoriy tuzilmasi

Monorepo, ildiz papkasi `hushyor/`:

```
hushyor/
├── HUSHYOR.md                 # shu fayl
├── README.md                  # qisqa: qanday ishga tushirish
├── docs/
│   ├── DECISIONS.md           # yangi qarorlar jurnali
│   ├── API.md                 # (ixtiyoriy) OpenAPI'dan avtomatik
│   └── PLAY_COMPLIANCE.md     # Google Play deklaratsiyalari matnlari
├── backend/
│   ├── pyproject.toml         # uv bilan
│   ├── uv.lock
│   ├── Dockerfile
│   ├── alembic.ini
│   ├── alembic/versions/
│   ├── app/
│   │   ├── main.py            # create_app()
│   │   ├── core/              # config, security, logging, errors, deps, entitlements
│   │   ├── db/                # base, session
│   │   ├── models/            # SQLAlchemy ORM
│   │   ├── schemas/           # Pydantic v2 (request/response)
│   │   ├── repositories/      # faqat DB bilan ishlash
│   │   ├── services/          # biznes mantiq
│   │   ├── api/v1/            # routerlar (yupqa qatlam)
│   │   ├── bot/               # aiogram 3: Telegram login bot
│   │   ├── integrations/      # fcm.py, (phase2) ai.py
│   │   ├── workers/           # arq: settings.py, tasks.py
│   │   └── blocklists/        # domen ro'yxatlarini yig'ish skriptlari
│   └── tests/
├── mobile/                    # Flutter loyiha (flavors: parent, child)
├── infra/
│   ├── docker-compose.yml         # dev
│   ├── docker-compose.prod.yml    # prod override (caddy, restart policy)
│   ├── Caddyfile
│   └── .env.example
├── Makefile
└── .github/workflows/ci.yml
```

---

## 6. Backend (FastAPI)

### 6.1 Texnologiyalar
- Python **3.12**, paket menejeri **uv**
- **FastAPI**, **Uvicorn** (gunicorn'siz, `--workers` env orqali)
- **SQLAlchemy 2.x (async)** + **asyncpg**, migratsiya uchun **Alembic**
- **Pydantic v2** + **pydantic-settings**
- **Redis** (`redis.asyncio`): login tokenlar, ulash kodlari, rate limit, kesh
- **arq**: fon vazifalari va cron
- **aiogram 3**: Telegram bot (webhook FastAPI route ichida)
- **PyJWT**: access va refresh tokenlar
- **httpx** + **google-auth**: FCM HTTP v1
- **structlog**: JSON loglar
- Test: **pytest**, **pytest-asyncio**, **httpx.AsyncClient**, Postgres compose ichidagi test bazasida
- Lint: **ruff** (lint + format), **mypy** (strict, models va tests uchun yumshatilgan)

### 6.2 Qatlamlar
```
router (api/v1/*.py)  →  service (services/*.py)  →  repository (repositories/*.py)  →  DB
        ↑ Pydantic schemas                ↑ domen qoidalari, entitlements, push
```
- Router faqat validatsiya qiladi, servisni chaqiradi va javob qaytaradi. Unda biznes mantiq bo'lmaydi.
- Servis repozitoriylarni dependency orqali oladi va tranzaksiyani boshqaradi.
- Repozitoriyda faqat so'rovlar bo'ladi. HTTP haqida hech narsa bilmaydi.
- Bog'liqliklar FastAPI `Depends` orqali beriladi. Global holat ishlatilmaydi.

### 6.3 Xatolar formati
```json
{ "error": { "code": "PAIRING_CODE_EXPIRED", "message": "Kod muddati tugagan", "details": {} } }
```
- `code` doim KATTA_HARF. Mobil ilova `message` ni emas, `code` ni o'qiydi va matnni o'z tarjimasidan oladi.
- 4xx xatolar `AppError(code, http_status)` orqali qaytariladi. 5xx xatolar logga yoziladi, foydalanuvchiga esa umumiy `INTERNAL_ERROR` qaytadi.

### 6.4 Pagination
Ro'yxatlar **cursor-based**: `?limit=20&cursor=<opaque>` → javob `{ "items": [...], "next_cursor": "..." | null }`.

### 6.5 Autentifikatsiya turlari
| Kim | Token | Muddati |
|---|---|---|
| Ota-ona | JWT access (`sub=user_id`, `typ=access`) | 15 daqiqa |
| Ota-ona | Refresh (tasodifiy satr, bazada SHA-256 xeshi saqlanadi, har ishlatilganda almashtiriladi) | 30 kun |
| Farzand qurilmasi | **Device token**: tasodifiy 48 bayt, bazada SHA-256 xeshi saqlanadi. Muddatsiz, uzilganda bekor qilinadi | — |

`Authorization: Bearer <token>`. Ota-ona va qurilma endpointlari bir-biridan qat'iy ajratilgan: `/device/*` faqat device tokenni qabul qiladi.

### 6.6 Entitlements (Premium'ga tayyorgarlik)
`core/entitlements.py`:
```python
class Plan(StrEnum): FREE = "free"; PREMIUM = "premium"
LIMITS = {
  Plan.FREE:    {"max_children": 1, "max_app_rules": 2, "location_history_days": 1,  "schedules": False, "gambling_block": False},
  Plan.PREMIUM: {"max_children": 3, "max_app_rules": None, "location_history_days": 30, "schedules": True,  "gambling_block": True},
}
```
MVP'da `.env` dagi `FORCE_PLAN=premium` hammaga Premium beradi. Servislar cheklovlarni **faqat shu modul orqali** tekshiradi.
Quyidagilar hech qachon pullik qilinmaydi: porno bloklash, o'chirishdan himoya, himoya o'chgani haqidagi signallar.

### 6.7 Fon vazifalari (arq)
| Vazifa | Davriyligi | Nima qiladi |
|---|---|---|
| `check_offline_devices` | 5 daqiqa | `last_seen_at < now - DEVICE_OFFLINE_MINUTES` bo'lgan faol qurilmalar uchun `device_offline` signalini yaratadi (bir qurilmaga bir marta, qayta ulanguncha) |
| `fcm_probe_devices` | 6 soat | Har bir qurilmaga yashirin FCM yuboradi. Javob `UNREGISTERED` bo'lsa → `app_uninstalled` signali (urgent) |
| `build_visits` | 30 daqiqa | Oxirgi joylashuv nuqtalaridan "tashriflar"ni hisoblaydi: 100 m radiusda 10 daqiqadan ko'p turgan joylar |
| `purge_old_data` | har kuni 03:00 | `LOCATION_RETENTION_DAYS` dan eski joylashuvlarni, `EVENT_RETENTION_DAYS` dan eski hodisalarni o'chiradi |
| `rebuild_blocklists` | har kuni 04:00 | Domen ro'yxatlarini manbalardan yangilaydi va yangi versiya faylini (gzip) yaratadi |
| `expire_time_requests` | 5 daqiqa | 30 daqiqadan eski `pending` so'rovlarni `expired` qiladi |
| `send_push` | navbat | Signallarni FCM orqali yuboradi (qayta urinish bilan, eksponensial kutish) |

---

## 7. Ma'lumotlar bazasi (PostgreSQL 16)

Hamma jadvallarda `id UUID` (v7 tavsiya etiladi, `uuid_utils` kutubxonasi) bor. Istisno: `locations` jadvalida `BIGSERIAL` ishlatiladi.
Hamma jadvallarda `created_at timestamptz default now()` bor. O'zgaradigan jadvallarda `updated_at` ham bor.
Hamma o'zgarishlar Alembic migratsiyalari orqali qilinadi. `create_all` ishlatilmaydi.

```text
users
  id, telegram_id BIGINT UNIQUE NOT NULL, telegram_username, first_name, last_name,
  phone (E.164), photo_url, language ('uz'|'ru'), plan ('free'|'premium'), plan_expires_at,
  timezone default 'Asia/Tashkent', created_at, updated_at, deleted_at

refresh_tokens
  id, user_id FK, token_hash UNIQUE, user_agent, expires_at, revoked_at, created_at

push_tokens
  id, user_id FK NULL, device_id FK NULL, fcm_token UNIQUE, app ('parent'|'child'), updated_at
  CHECK (user_id IS NOT NULL OR device_id IS NOT NULL)

children
  id, parent_id FK users, name, birth_year SMALLINT, avatar ('boy_1'|'girl_2'|... yoki url),
  policy_version INT default 1, created_at, updated_at, deleted_at

devices
  id, child_id FK, token_hash UNIQUE, manufacturer, model, os_version (sdk int), app_version,
  paired_at, last_seen_at, battery_level SMALLINT, is_charging BOOL,
  protection JSONB   -- {"accessibility":true,"usage":true,"vpn":true,"admin":true,
                     --  "location":true,"notifications":true,"battery_unrestricted":true,
                     --  "private_dns_bypass":false}
  status ('active'|'unlinked'), unlinked_at, offline_alerted_at

installed_apps
  id, device_id FK, package_name, label, category (Android category yoki 'game'), is_gambling BOOL,
  icon_url NULL, first_seen_at, last_seen_at, removed_at
  UNIQUE(device_id, package_name)

app_rules
  id, child_id FK, package_name, mode ('allowed'|'blocked'|'limited'),
  daily_limit_minutes SMALLINT NULL, days SMALLINT (bitmask Du=1..Ya=64, default 127), updated_at
  UNIQUE(child_id, package_name)

schedules
  id, child_id FK, kind ('sleep'|'school'|'family'|'custom'), title, start_local TIME, end_local TIME,
  days SMALLINT bitmask, enabled BOOL, allowed_packages TEXT[] default '{}', updated_at
  -- end_local < start_local bo'lsa, vaqt yarim tundan o'tadi (22:00–07:00)

usage_daily
  id, device_id FK, day DATE (Asia/Tashkent bo'yicha), package_name, foreground_seconds INT, launches INT
  UNIQUE(device_id, day, package_name)

locations
  id BIGSERIAL, device_id FK, recorded_at timestamptz, lat DOUBLE, lon DOUBLE,
  accuracy_m REAL, speed_mps REAL NULL, battery SMALLINT NULL, created_at
  INDEX (device_id, recorded_at DESC)

places               -- geofence
  id, child_id FK, name, kind ('home'|'school'|'other'), lat, lon, radius_m SMALLINT (50..1000),
  notify_enter BOOL, notify_exit BOOL

visits               -- "borgan joylari"
  id, device_id FK, place_id FK NULL, lat, lon, arrived_at, left_at NULL, address NULL
  INDEX (device_id, arrived_at DESC)

web_filter_settings
  child_id PK FK, block_adult BOOL default true, block_gambling BOOL default true,
  force_safe_search BOOL default true, custom_blocked TEXT[], custom_allowed TEXT[], updated_at

blocklist_domains
  domain TEXT, category ('adult'|'gambling'), source TEXT, added_at
  PRIMARY KEY (domain, category)

blocklist_versions
  id, category, version INT, domain_count INT, file_path, sha256, created_at
  UNIQUE(category, version)

device_events        -- qurilmadan kelgan xom hodisalar
  id, device_id FK, child_id FK, type TEXT, payload JSONB, occurred_at, created_at
  INDEX (child_id, occurred_at DESC)

alerts               -- ota-onaga ko'rsatiladigan signallar
  id, parent_id FK, child_id FK, type TEXT, severity ('urgent'|'important'|'info'),
  title TEXT, body TEXT, payload JSONB, dedupe_key TEXT NULL, count INT default 1,
  created_at, last_occurred_at, read_at NULL
  INDEX (parent_id, created_at DESC); UNIQUE(dedupe_key) WHERE read_at IS NULL

time_requests
  id, child_id FK, device_id FK, package_name NULL, minutes SMALLINT, status
  ('pending'|'approved'|'rejected'|'expired'), approved_minutes NULL, created_at, decided_at

overrides            -- tasdiqlangan qo'shimcha vaqtlar va "hozir qulflash"
  id, child_id FK, kind ('extra_time'|'lock'), package_name NULL, minutes NULL,
  starts_at, ends_at, created_by_user_id, created_at

parent_pins
  child_id PK FK, pin_hash TEXT (PBKDF2-SHA256, 200k iter, salt), updated_at
```

**Policy versiyasi:** farzandga tegishli quyidagi jadvallardan biri o'zgarsa, servis `children.policy_version += 1` qiladi va qurilmaga `policy_updated` push yuboradi:
- `app_rules`, `schedules`, `web_filter_settings`, `overrides`, `places`, `parent_pins`.

---

## 8. API (v1)

Bazaviy yo'l: `/api/v1`. OpenAPI hujjati `/docs` da, prod'da faqat `APP_ENV != prod` bo'lganda ochiladi.

### 8.1 Auth (ota-ona)
| Method | Yo'l | Tavsif |
|---|---|---|
| POST | `/auth/telegram/start` | body `{client_nonce}` → `{login_token, bot_url, expires_in}` (§9) |
| POST | `/auth/telegram/status` | body `{login_token, client_nonce}` → `{status:"pending"}` yoki `{status:"confirmed", access_token, refresh_token, user}` |
| POST | `/auth/refresh` | `{refresh_token}` → yangi juftlik (eski refresh bekor qilinadi) |
| POST | `/auth/logout` | refresh tokenni bekor qiladi, push tokenni o'chiradi |
| POST | `/telegram/webhook` | Telegram bot webhook. `X-Telegram-Bot-Api-Secret-Token` sarlavhasi tekshiriladi |

### 8.2 Profil
`GET /me`, `PATCH /me` (`first_name`, `language`), `DELETE /me` (yumshoq o'chirish va barcha qurilmalarni uzish), `PUT /me/push-token` `{fcm_token}`

### 8.3 Farzandlar (ota-ona)
| Method | Yo'l | Tavsif |
|---|---|---|
| GET/POST | `/children` | ro'yxat / yaratish `{name, birth_year, avatar}` (entitlement `max_children`) |
| GET/PATCH/DELETE | `/children/{id}` | — |
| POST | `/children/{id}/pairing-code` | `{code:"482915", qr_payload, expires_at}` (10 daqiqa) |
| GET | `/children/{id}/devices` | ulangan qurilmalar va himoya holati |
| DELETE | `/children/{id}/devices/{device_id}` | qurilmani uzish: `unlink` buyrug'i va token bekor qilinadi |
| GET | `/children/{id}/dashboard?day=YYYY-MM-DD` | bosh sahifa uchun yig'ma ma'lumot (bitta so'rovda) |
| GET | `/children/{id}/apps` | o'rnatilgan ilovalar va har birining qoidasi |
| PUT | `/children/{id}/apps/{package}/rule` | `{mode, daily_limit_minutes?, days?}` |
| GET/POST | `/children/{id}/schedules` | — |
| PATCH/DELETE | `/children/{id}/schedules/{sid}` | — |
| GET | `/children/{id}/usage?from=&to=` | kunlik statistika (grafik uchun) |
| GET | `/children/{id}/location/latest` | oxirgi nuqta, `recorded_at` va batareya |
| GET | `/children/{id}/locations?day=YYYY-MM-DD` | kunlik trek (soddalashtirilgan, maks. 500 nuqta) |
| GET | `/children/{id}/visits?day=` | "borgan joylari" |
| GET/POST | `/children/{id}/places` | — |
| PATCH/DELETE | `/children/{id}/places/{pid}` | — |
| GET/PATCH | `/children/{id}/web-filter` | — |
| POST | `/children/{id}/commands` | `{type:"lock_now", minutes?}`, `{type:"unlock"}`, `{type:"sync"}` |
| PUT | `/children/{id}/pin` | `{pin:"1234"}` (4–6 raqam) |

### 8.4 Signallar va so'rovlar (ota-ona)
`GET /alerts?child_id=&severity=&cursor=`, `POST /alerts/{id}/read`, `POST /alerts/read-all?child_id=`,
`GET /alerts/unread-count`,
`GET /time-requests?status=pending`, `POST /time-requests/{id}/approve {minutes}`, `POST /time-requests/{id}/reject`

### 8.5 Qurilma (farzand, device token bilan)
| Method | Yo'l | Tavsif |
|---|---|---|
| POST | `/devices/pair` | **tokensiz**. `{code, manufacturer, model, os_version, app_version}` → `{device_id, device_token, child:{id,name}}`. Rate limit: bir IP'dan daqiqasiga 5 ta urinish |
| GET | `/device/policy` | `If-None-Match: "<policy_version>"` → `304` yoki to'liq policy (§8.6) |
| POST | `/device/heartbeat` | `{battery_level, is_charging, protection{...}, app_version}` → `{server_time, policy_version}` |
| PUT | `/device/apps` | o'rnatilgan ilovalarning to'liq ro'yxati (diff serverda hisoblanadi) |
| POST | `/device/usage` | `{day, items:[{package_name, foreground_seconds, launches}]}` (upsert) |
| POST | `/device/locations` | `{points:[{recorded_at, lat, lon, accuracy_m, speed_mps?, battery?}]}` (maks. 500 ta) |
| POST | `/device/events` | `{events:[{type, occurred_at, payload}]}` (maks. 200 ta) |
| POST | `/device/time-requests` | `{package_name?, minutes}` |
| GET | `/device/blocklists/{category}` | `If-None-Match: "<version>"` → `304` yoki `application/gzip` (har qatorda bitta domen) |
| PUT | `/device/push-token` | `{fcm_token}` |
| POST | `/device/commands/{id}/ack` | buyruq bajarildi |

### 8.6 Policy JSON (qurilmaga beriladigan yagona hujjat)
```json
{
  "version": 42,
  "timezone": "Asia/Tashkent",
  "pin": { "hash": "pbkdf2_sha256$200000$<salt>$<hash>" },
  "apps": [
    { "package": "com.instagram.android", "mode": "limited", "daily_limit_minutes": 60, "days": 127 },
    { "package": "com.zhiliaoapp.musically", "mode": "blocked" }
  ],
  "schedules": [
    { "kind": "sleep", "start": "22:00", "end": "07:00", "days": 127,
      "allowed_packages": ["<default_dialer>", "<default_sms>"] }
  ],
  "overrides": [
    { "kind": "extra_time", "package": "com.google.android.youtube", "minutes": 30,
      "ends_at": "2026-12-17T19:30:00Z" },
    { "kind": "lock", "ends_at": "2026-12-17T18:00:00Z" }
  ],
  "web_filter": {
    "block_adult": true, "block_gambling": true, "force_safe_search": true,
    "custom_blocked": ["example-bad.com"], "custom_allowed": ["school.uz"],
    "blocklist_versions": { "adult": 12, "gambling": 57 }
  },
  "gambling_auto_block": true,
  "always_allowed": ["uz.hushyor.kids", "<default_dialer>", "<default_sms>"],
  "places": [ { "id": "…", "name": "Maktab", "lat": 41.31, "lon": 69.28, "radius_m": 150 } ],
  "location": { "interval_sec": 300, "min_distance_m": 50 }
}
```
`<default_dialer>` va `<default_sms>` qiymatlarini qurilma o'zi `TelecomManager` va `Telephony.Sms.getDefaultSmsPackage` orqali aniqlaydi.

### 8.7 Qurilma hodisalari (`device_events.type`) → signallar
| Hodisa | Payload | Signal | Daraja | Takrorlarni birlashtirish |
|---|---|---|---|---|
| `site_blocked` | `{domain, category}` | "Nomaqbul saytga kirish urinishi — bloklandi" | important | `child+category+domain`, 30 daqiqa |
| `gambling_app_installed` | `{package, label}` | "1xBet ilovasi o'rnatildi — bloklandi" | important | `child+package` |
| `app_installed` | `{package, label}` | — (faqat ro'yxatni yangilaydi) | — | — |
| `limit_reached` | `{package}` | "Instagram limiti tugadi" | info | `child+package+day` |
| `protection_disabled` | `{component}` (vpn, accessibility, admin, usage, location, private_dns) | "Himoya o'chirildi: …" | urgent | `child+component`, qayta yoqilguncha |
| `protection_restored` | `{component}` | ochiq signal "hal qilindi" deb belgilanadi | — | — |
| `uninstall_attempt` | `{source}` | "Ilovani o'chirishga urindi — to'xtatildi" | urgent | 10 daqiqa |
| `admin_disable_requested` | — | "Himoyani o'chirishga urinmoqda" | urgent | 10 daqiqa |
| `pin_failed` | `{attempts}` | 3 marta noto'g'ri kiritilganda: "PIN kod noto'g'ri kiritildi" | important | 30 daqiqa |
| `place_enter` / `place_exit` | `{place_id}` | "Ali Maktabga keldi (08:02)" | info | — |
| (server) `device_offline` | — | "Ali telefoni bilan aloqa uzildi" | important | qayta ulanguncha |
| (server) `app_uninstalled` | — | "Hushyor Kids o'chirildi" | urgent | — |
| (server) `time_request` | `{package, minutes}` | "Ali YouTube uchun +30 daqiqa so'ramoqda" | important (tugmali) | — |

Signal matnlari backend'da **o'zbekcha va ruscha** shablonlardan foydalanuvchi tiliga qarab yaratiladi (`services/alert_templates.py`).

**FCM kanallari** (ota-ona ilovasi):
- `urgent`: yuqori muhimlik, ovoz bilan;
- `important`: oddiy;
- `info`: ovozsiz.

---

## 9. Telegram orqali kirish

**Usul:** Telegram bot deep-link. Ilova serverdan bir martalik token oladi, foydalanuvchi botga o'tib "Start"ni bosadi va telefon raqamini yuboradi, keyin ilova token holatini so'rab turadi.

```
Ilova                         Backend (Redis)                       Telegram bot
  │ client_nonce = rand(32)        │                                      │
  │── POST /auth/telegram/start ──▶│ login:{token} = {nonce_hash, pending}│
  │◀─ {login_token, bot_url} ──────│  TTL 300s                            │
  │ url_launcher(bot_url) ───────────────────────────────────────────────▶│ /start login_<token>
  │                                │◀── webhook update ───────────────────│
  │                                │   token tekshiriladi (pending, TTL)   │
  │                                │── "📱 Raqamni yuborish" (request_contact) ─▶ foydalanuvchi
  │                                │◀── contact (contact.user_id == from.id) ────
  │                                │ users upsert (telegram_id, ism, username, phone)
  │                                │ login:{token} = {confirmed, user_id} │
  │                                │── "✅ Tayyor! Hushyor ilovasiga qayting" ─▶
  │ (har 2 sekundda + ilova qayta ochilganda)
  │── POST /auth/telegram/status ─▶│ nonce tekshiriladi → JWT juftligi beriladi, token o'chiriladi
  │◀─ {confirmed, tokens, user} ───│                                      │
```

**Qoidalar:**
- `bot_url = https://t.me/{TELEGRAM_BOT_USERNAME}?start=login_{token}`. Token `secrets.token_urlsafe(24)` bilan yaratiladi (32 belgi, faqat `[A-Za-z0-9_-]`). Telegram `start` parametri 64 belgigacha ruxsat beradi.
- `client_nonce` faqat ilovada saqlanadi, Redis'da uning SHA-256 xeshi turadi. Status so'rovida nonce mos kelmasa → `404`. Shu tarzda tokenni boshqa odam "o'g'irlab" kira olmaydi.
- Telefon raqami **faqat birinchi ro'yxatdan o'tishda** so'raladi. Keyingi kirishlarda `/start` dan keyin darhol tasdiqlanadi.
- Kontakt boshqa odamniki bo'lsa (`contact.user_id != from.id`), rad etiladi va "Iltimos, o'z raqamingizni yuboring" deb javob beriladi.
- Bot matnlari o'zbekcha. Foydalanuvchining `language_code` qiymati `ru` bo'lsa, ruscha.
- Bot buyruqlari: `/start`, `/help` (qo'llab-quvvatlash kontakti). Boshqa xabarlarga qisqa yo'riqnoma bilan javob beriladi.
- Webhook ishga tushishda `setWebhook(url, secret_token=TELEGRAM_WEBHOOK_SECRET)` chaqiriladi. Dev muhitida esa `long polling` ishlatiladi (`BOT_MODE=polling`).

**Ilovadagi ekran:** "Telegram orqali kirish" tugmasi → bot ochiladi → ilovaga qaytilganda "Tasdiqlanmoqda…" holati chiqadi → avtomatik ravishda bosh sahifaga o'tiladi. 5 daqiqada tasdiqlanmasa, "Qayta urinish" tugmasi chiqadi.

---

## 10. Farzand qurilmasini ulash

1. Ota-ona farzand profilini yaratadi → "Telefonni ulash" → `POST /children/{id}/pairing-code`.
2. Ekranda katta harflar bilan **6 xonali kod** (masalan `482 915`) va **QR** (`hushyor://pair?code=482915`) ko'rsatiladi, yonida 10 daqiqalik teskari hisoblagich.
3. Farzand telefoniga **Hushyor Kids** o'rnatiladi → kod kiritiladi yoki QR skanerlanadi → `POST /devices/pair`.
4. Backend Redis'dagi `pair:{code}` → `child_id` yozuvini tekshiradi, kodni o'chiradi (bir martalik), `devices` jadvaliga yozuv qo'shadi va `device_token` qaytaradi.
5. Ota-ona ilovasi kodni har 3 sekundda yoki push orqali kuzatadi → "✅ Ali telefoni ulandi" degan xabar chiqadi.
6. Farzand ilovasi rozilik ekranini va ruxsatlar ustasini ko'rsatadi (§12.6). Barcha ruxsatlar berilmaguncha bosh sahifaga o'tib bo'lmaydi. Ota-ona ilovasida esa "Sozlash davom etmoqda: 4/7" ko'rinib turadi.

**Kod generatsiyasi:** `secrets.randbelow(10**6)`, 6 xonaga to'ldiriladi. Shu kod hozir faol bo'lsa, qayta yaratiladi.
**Brute-force himoyasi:**
- bir IP'dan daqiqasiga 5 ta urinish;
- bir kodga 5 ta noto'g'ri urinishdan keyin kod bekor qilinadi.

**Uzish:** ota-ona "Qurilmani uzish" ni bosadi → `unlink` buyrug'i yuboriladi → qurilma barcha cheklovlarni olib tashlaydi, VPN'ni to'xtatadi, `DevicePolicyManager.removeActiveAdmin` chaqiradi va "Qurilma uzildi, ilovani o'chirishingiz mumkin" ekranini ko'rsatadi → token bekor qilinadi.

---

## 11. Android native qatlami (faqat `child` flavor)

### 11.1 Joylashuv va asosiy tamoyil
Barcha native kod faqat child flavor'ga tegishli source set'da yoziladi: `mobile/android/app/src/child/kotlin/uz/hushyor/guard/...`.
Maxsus ruxsatlar va servislar deklaratsiyasi faqat `src/child/AndroidManifest.xml` da bo'ladi. Parent ilovaga ular kirmasligi shart.

Native qism **Flutter'siz to'liq ishlay olishi** kerak:
- qoidalarni o'zi o'qiydi va qo'llaydi;
- hodisalarni o'zi yig'adi va yuboradi;
- qoidalarni serverdan o'zi sinxronlaydi.

Flutter faqat ruxsatlar ustasi, holat ekranlari va farzandning bosh sahifasi uchun.

### 11.2 Modullar
```
guard/
├── GuardChannel.kt            # MethodChannel "uz.hushyor/guard" + EventChannel "uz.hushyor/guard/events"
├── config/Credentials.kt      # EncryptedSharedPreferences: apiBaseUrl, deviceToken
├── net/ApiClient.kt           # OkHttp + kotlinx.serialization; /device/* endpointlari
├── data/                      # Room: EventEntity, LocationEntity, UsageSessionEntity; PolicyStore (JSON fayl)
├── policy/
│   ├── Policy.kt              # @Serializable data class'lar (§8.6)
│   └── PolicyEngine.kt        # SOF Kotlin: decide(pkg, nowLocal, usedSeconds) → Allow | Block(reason, until)
├── accessibility/
│   ├── GuardAccessibilityService.kt   # foreground ilovani aniqlash, cheklash, sozlamalar himoyasi
│   ├── ForegroundTracker.kt           # sessiya vaqtlarini hisoblash
│   ├── BlockOverlay.kt                # TYPE_ACCESSIBILITY_OVERLAY (SYSTEM_ALERT_WINDOW kerak emas)
│   ├── PinOverlay.kt
│   └── SettingsGuard.kt               # OEM'ga xos ekran aniqlagichlari
├── vpn/
│   ├── DnsVpnService.kt       # faqat DNS uchun TUN
│   ├── DnsPacket.kt           # IPv4/IPv6 + UDP + DNS so'rov/javob parse va build (sof, test qilinadigan)
│   ├── DomainMatcher.kt       # suffix bo'yicha moslashtirish (sub.domain.com → domain.com)
│   ├── BlocklistStore.kt      # gzip ro'yxatlarni yuklash, versiya, xotirada ixcham saqlash
│   └── SafeSearch.kt          # google/youtube/bing qayta yo'naltirish
├── admin/GuardDeviceAdminReceiver.kt
├── location/LocationTracker.kt        # FusedLocationProviderClient
├── usage/UsageCollector.kt            # UsageStatsManager → kunlik yig'indi
├── apps/AppInventory.kt               # <queries> LAUNCHER orqali, QUERY_ALL_PACKAGES'siz
├── apps/GamblingDetector.kt           # paket va nom bo'yicha qora ro'yxat va kalit so'zlar
├── service/GuardForegroundService.kt  # foregroundServiceType="location", doimiy bildirishnoma
├── service/BootReceiver.kt            # BOOT_COMPLETED, MY_PACKAGE_REPLACED
├── work/PolicySyncWorker.kt, UploadWorker.kt, HeartbeatWorker.kt (15 daqiqa, WorkManager)
└── fcm/GuardMessagingService.kt       # data xabarlar: policy_updated, command, ping
```

### 11.3 Ilovalarni cheklash
- `GuardAccessibilityService` `TYPE_WINDOW_STATE_CHANGED` hodisasidan foreground paketni aniqlaydi.
- Ilova foreground'da turganda har **30 sekundda** `PolicyEngine.decide()` chaqiriladi. U quyidagilarni hisobga oladi:
  - qoidalar;
  - kun tartibi;
  - overrides;
  - bugungi foydalanish (`ForegroundTracker` ma'lumoti, vaqti-vaqti bilan `UsageStatsManager.queryEvents` bilan solishtiriladi).
- Natija `Block` bo'lsa: `BlockOverlay` sababga mos ekranni ko'rsatadi (vaqt tugadi / bloklangan / uyqu vaqti / qulflangan), keyin `performGlobalAction(GLOBAL_ACTION_HOME)` bajariladi.
- `always_allowed` ro'yxatidagi ilovalar (Hushyor Kids, standart telefon va SMS ilovalari) **hech qachon** bloklanmaydi.
- Ishga tushirish ekrani (launcher), tizim UI va klaviaturalar e'tiborga olinmaydi.

### 11.4 Sozlamalar himoyasi (o'chirishdan himoya)
`SettingsGuard` quyidagi ekranlar ochilganini aniqlaydi:
- `com.android.settings` va OEM variantlari: `com.miui.securitycenter`, `com.samsung.android.lool`, `com.coloros.safecenter`…;
- ekranda "Hushyor" matni bor ilova sahifasi;
- Accessibility, qurilma administratori, VPN, Private DNS va "Usage access" sahifalari;
- `com.google.android.packageinstaller` / `com.android.packageinstaller` dagi o'chirish dialogi.

Shunday ekran ochilsa: `PinOverlay` chiqadi. PIN to'g'ri bo'lsa, 5 daqiqa ruxsat beriladi. Noto'g'ri bo'lsa yoki "Bekor qilish" bosilsa → `GLOBAL_ACTION_BACK` + hodisa: `uninstall_attempt` yoki `pin_failed`.

Bu aniqlash har xil telefonlarda turlicha ishlaydi. Shuning uchun aniqlagichlar ma'lumot sifatida (`settings_guard_rules.json`) yoziladi va kamida **Samsung, Xiaomi/Redmi, Pixel** telefonlarida sinab ko'riladi.

`GuardDeviceAdminReceiver.onDisableRequested()` chaqirilganda: `admin_disable_requested` hodisasi darhol yuboriladi va PIN oynasi chiqadi.

### 11.5 Sayt filtri (DnsVpnService)
- `VpnService.Builder`:
  - TUN interfeysi `10.111.222.1/32`;
  - DNS server sifatida `10.111.222.2`;
  - marshrut **faqat** `10.111.222.2/32` uchun (IPv6 uchun ham xuddi shunday, `fd00::2/128`);
  - natijada telefon faqat DNS so'rovlarini TUN orqali yuboradi, qolgan trafik to'g'ridan-to'g'ri ketadi.
- TUN'dan kelgan har bir DNS so'rovi parse qilinadi → domen `DomainMatcher` orqali tekshiriladi:
  1. `custom_allowed` ro'yxatida bo'lsa → ruxsat;
  2. `custom_blocked`, adult yoki gambling ro'yxatida bo'lsa → `0.0.0.0` / `::` javobi qaytadi va `site_blocked` hodisasi yoziladi;
  3. `force_safe_search` yoqilgan bo'lsa:
     - `www.google.*` → `forcesafesearch.google.com` IP manzili;
     - `www.youtube.com`, `m.youtube.com` → `restrict.youtube.com`;
     - `www.bing.com` → `strict.bing.com`;
  4. qolganlari upstream'ga yuboriladi. Upstream: **Cloudflare for Families `1.1.1.3` / `1.0.0.3`** (malware va kattalar kontentini bloklaydi). So'rov `protect()` qilingan `DatagramSocket` orqali ketadi.
- Upstream javobida `0.0.0.0` qaytsa, bu ham `site_blocked` (`category: "adult"`, `source: "upstream"`) hodisasi sifatida yoziladi. Shunda katta ro'yxatni telefonga yuklamasdan ham keng qamrov olinadi.
- **Telefondagi ro'yxatlar:**
  - `gambling`: to'liq. O'zbekistondagi bukmeker domenlari va ularning "zerkalo"lari, kuniga yangilanadi;
  - `adult`: eng mashhur ~200–300 ming domen.
  Xotira tejash uchun domenlar 64-bitli xesh (`xxh3`) qilinib, tartiblangan `LongArray` da saqlanadi va binary search bilan qidiriladi.
- `onRevoke()` chaqirilsa yoki VPN o'chsa → `protection_disabled{component:"vpn"}` hodisasi yoziladi va farzandga "Himoyani qayta yoqing" bildirishnomasi chiqadi.
- Private DNS aniq host nomiga o'rnatilgan bo'lsa (`LinkProperties.privateDnsServerName != null`), DNS VPN'ni chetlab o'tadi → `protection_disabled{component:"private_dns"}` hodisasi yoziladi.
- Bloklangan saytni ochishga urinilganda brauzer odatda xato ko'rsatadi. Shuning uchun Accessibility qismi farzandga qisqa "🛡 Bu sayt bloklandi" overlay'ini ko'rsatadi (2–3 sekund).

### 11.6 Qimor ilovalarini aniqlash
`GamblingDetector`:
1. paket nomlari ro'yxati: serverdan policy bilan keladi va ilovaga ham kiritilgan;
2. ilova nomi yoki paketidagi kalit so'zlar: `1xbet, mostbet, melbet, pin-up, pinup, betwinner, 22bet, parimatch, linebet, aviator, lucky jet, casino, kazino, slot`.
   2-band uchun natija "shubhali" deb belgilanadi. Ilova avtomatik bloklanmaydi, faqat ota-onaga ko'rsatiladi.

Yangi ilova o'rnatilganda (`PACKAGE_ADDED` va inventarizatsiya):
- qimor ilovasi bo'lsa va `gambling_auto_block=true` → hodisa yoziladi va ilova darhol bloklanadi.

### 11.7 Joylashuv
- `FusedLocationProviderClient`: `Priority.PRIORITY_BALANCED_POWER_ACCURACY`, interval 300 sekund, `minUpdateDistanceMeters=50`.
- Ruxsatlar:
  - `ACCESS_FINE_LOCATION` + `ACCESS_BACKGROUND_LOCATION` (Google Play'da deklaratsiya va video talab qilinadi);
  - foreground servis turi: `location`.
- Nuqtalar Room'ga yoziladi → `UploadWorker` (yoki servis) har 5 daqiqada to'plab yuboradi. Internet bo'lmasa, navbatda turadi (maksimum 5 000 nuqta, eskilari o'chiriladi).
- Geofence'lar serverda tekshiriladi: yangi nuqta kelganda servis `places` bilan solishtiradi va kirish yoki chiqish hodisasini yaratadi. Qurilmadagi Geofencing API MVP'da ishlatilmaydi.

### 11.8 Doimiy ishlash
- `GuardForegroundService` doimiy bildirishnoma ko'rsatadi: "🛡 Hushyor himoyasi faol". Bu majburiy va yashirilmaydi.
- `BootReceiver` telefon yonganda servisni qayta ishga tushiradi.
- Ruxsatlar ustasida batareya cheklovini o'chirish so'raladi (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`) va OEM uchun "Avtozapusk" sozlamalari ochiladi. OEM intent'lari ro'yxati `oem_autostart.json` faylida saqlanadi.

### 11.9 MethodChannel API (`uz.hushyor/guard`)
| Metod | Javob |
|---|---|
| `setCredentials({apiBaseUrl, deviceToken})` | — |
| `getProtectionStatus()` | `{accessibility, usage, vpn, admin, location, backgroundLocation, notifications, batteryUnrestricted, privateDnsBypass}` |
| `openAccessibilitySettings()`, `openUsageAccessSettings()`, `requestVpn()`, `requestDeviceAdmin()`, `requestIgnoreBatteryOptimizations()`, `openAutostartSettings()`, `openAppNotificationSettings()` | `bool` (ochildimi) |
| `startGuard()` / `syncNow()` | — |
| `getTodaySummary()` | `{usedMinutes, limitMinutes?, apps:[{package,label,usedMinutes,limitMinutes?}]}` |
| `getInstalledApps()` | `[{package,label,iconBase64}]` |
| `requestExtraTime({package?, minutes})` | — |
| `unlinkLocal()` | — |

EventChannel holat o'zgarishlarini (`protection_changed`, `policy_applied`) Flutter'ga uzatadi.

### 11.10 FCM (child)
`firebase_messaging` plaginining servisi child manifest'ida `tools:node="remove"` bilan olib tashlanadi. Uning o'rniga native `GuardMessagingService` ishlatiladi, chunki data xabarlari Flutter ishlamay turganda ham qayta ishlanishi kerak.

| Xabar turi | Qurilma nima qiladi |
|---|---|
| `policy_updated` | `PolicySyncWorker` ishga tushadi |
| `command` | `lock_now`, `unlock`, `sync` yoki `unlink` bajariladi, keyin `ack` yuboriladi |
| `ping` | heartbeat yuboriladi |

Token yangilanganda native qism `PUT /device/push-token` ni chaqiradi.

---

## 12. Mobil ilova (Flutter)

### 12.1 Paketlar
- Holat boshqaruvi: `flutter_bloc`, `equatable`
- Marshrutlash: `go_router`
- Tarmoq: `dio`, `retrofit` + `retrofit_generator`, `json_serializable`, `freezed`
- DI: `get_it` + `injectable`
- Saqlash: `flutter_secure_storage` (tokenlar), `shared_preferences` (oddiy sozlamalar)
- Firebase: `firebase_core`, `firebase_messaging` (parent), `flutter_local_notifications`
- Xarita: `flutter_map` + `latlong2`. Tile URL `.env`/flavor config'dan olinadi: kalitli provayder (MapTiler yoki Stadia, "light/pastel" uslub). To'g'ridan-to'g'ri `tile.openstreetmap.org` prod'da **ishlatilmaydi**
- QR: `mobile_scanner` (child), `qr_flutter` (parent)
- Boshqalar: `url_launcher`, `intl` + `flutter_localizations` (ARB), `fl_chart`, `lottie` (ixtiyoriy), `cached_network_image`
- Ikonkalar: `lucide_icons_flutter` (yumaloq chiziqli ikonkalar)
- Ilova ikonkasi va splash: `flutter_launcher_icons`, `flutter_native_splash` (har bir flavor uchun alohida)
- Dev: `build_runner`, `very_good_analysis` (lint), `bloc_test`, `mocktail`

### 12.2 Flavor'lar
- `android/app/build.gradle(.kts)` → `productFlavors { parent { applicationId "uz.hushyor.app" }, child { applicationId "uz.hushyor.kids" } }` (`flavorDimensions "app"`)
- Har bir flavor uchun alohida `google-services.json`: `android/app/src/parent/` va `android/app/src/child/`
- Kirish nuqtalari: `lib/main_parent.dart`, `lib/main_child.dart`
- Ishga tushirish:
  ```
  flutter run --flavor parent -t lib/main_parent.dart --dart-define=API_BASE_URL=http://10.0.2.2:9000/api/v1
  flutter run --flavor child  -t lib/main_child.dart  --dart-define=API_BASE_URL=http://10.0.2.2:9000/api/v1
  ```
  - Emulyatorda `10.0.2.2` = kompyuter. **Haqiqiy telefonda** kompyuterning Wi‑Fi IP'si yoziladi: `API_BASE_URL=http://192.168.x.x:9000/api/v1` (telefon va kompyuter bitta tarmoqda; Windows firewall 9000-portni ochishi kerak).
  - Haqiqiy ma'lumot oqimi: ota-ona "Farzand qo'shish" → 6 xonali kod → child ilovada kod kiritiladi → "Foydalanish ma'lumotlariga ruxsat" → `SyncWorker` (WorkManager, har 15 daqiqada + ilova ochilganda) `POST /device/heartbeat`, `PUT /device/apps`, `POST /device/usage` yuboradi → ota-ona ilovasi `GET /children/{id}/dashboard` va `/apps` dan o'qiydi.
  - Hozircha native kod `android/app/src/main/kotlin/uz/hushyor/hushyor/guard/` da (ikkala flavor'da), lekin `PACKAGE_USAGE_STATS` ruxsati faqat `src/child/AndroidManifest.xml` da.
  - Emulyatorda joy kam bo'lsa: `flutter build apk --flavor child -t lib/main_child.dart --split-per-abi --target-platform android-x64 ...`
- ⚠️ **Windows'da Flutter buyruqlarini `D:\...` (katta harfli disk) yo'lidan ishga tushir.** `d:\...` dan ishlatilsa, soxta `/*1*/ /*2*/` turdagi type xatolari chiqadi (avvalgi loyihada tekshirilgan).

### 12.3 Papka tuzilmasi (feature-first, clean architecture)
```
lib/
├── main_parent.dart, main_child.dart
├── app/                    # bootstrap(), AppConfig(flavor, apiBaseUrl), router_parent.dart, router_child.dart, di.dart
├── core/
│   ├── theme/              # colors.dart, typography.dart, spacing.dart, radii.dart, theme.dart
│   ├── widgets/            # dizayn tizimi komponentlari (§13.4)
│   ├── network/            # dio_client.dart, auth_interceptor.dart (refresh), api_error.dart
│   ├── storage/            # secure_store.dart
│   ├── l10n/               # arb fayllar: app_uz.arb (asosiy), app_ru.arb
│   ├── platform/           # guard_channel.dart (child)
│   └── utils/              # formatters (daqiqa → "2 s 15 daq"), date utils (Asia/Tashkent)
└── features/
    ├── auth/               # Telegram login (parent)
    ├── onboarding/         # splash, welcome, mode select (parent)
    ├── children/           # ro'yxat, yaratish, tahrirlash
    ├── pairing/            # parent: kod/QR ko'rsatish; child: kod kiritish/skanerlash
    ├── dashboard/          # parent bosh sahifa
    ├── alerts/             # signallar + time requests
    ├── apps/               # ilovalar ro'yxati + limit bottom sheet
    ├── schedules/
    ├── web_filter/
    ├── location/           # xarita, trek, visits, places
    ├── protection/         # himoya holati, PIN, uzish (parent)
    ├── settings/
    ├── child_setup/        # child: rozilik + ruxsatlar ustasi
    └── child_home/         # child: bosh sahifa, vaqt so'rash
```
Har bir feature ichida:
- `data/`: DTO, remote datasource, repository implementatsiyasi;
- `domain/`: entity va repository interfeysi;
- `presentation/`: bloc, cubit, pages, widgets.

### 12.4 Qoidalar
- Ranglar, o'lchamlar va matnlar **qattiq yozilmaydi**: faqat `AppColors`, `AppSpacing` va `context.l10n` orqali olinadi.
- Widget'lar ichida biznes mantiq bo'lmaydi. Hamma narsa bloc yoki cubit'da.
- Ma'lumot yuklanadigan har bir ekranda uchta holat bo'ladi: `loading` (skeleton), `error` ("Qayta urinish" tugmasi bilan), `empty` (illyustratsiya bilan).
- Pull-to-refresh: bosh sahifa, signallar, ilovalar va joylashuv ekranlarida.
- 401 kelsa → refresh tokenni yangilash va so'rovni qayta yuborish. Refresh ham muvaffaqiyatsiz bo'lsa → login ekraniga o'tish.
- Faqat portret rejim. Tizimdagi katta shrift sozlamasini qo'llab-quvvatlash (textScaler 1.3 gacha layout buzilmasin).

---

## 13. Dizayn tizimi va ekranlar

**Uslub:** "Soft Bento", yorug' (light) mavzu. Dark mavzu MVP'da yo'q.
Ekran rangli, katta yumaloq "bento" kartalarga bo'lingan. Raqamlar katta, joy ko'p, har ekranda bitta asosiy harakat.

### 13.1 Ranglar (`AppColors`)
| Token | Hex | Qo'llanishi |
|---|---|---|
| `pearl` | `#F5F4F0` | ilova foni |
| `white` | `#FFFFFF` | neytral kartalar, ro'yxat qatorlari |
| `ink` | `#0F1222` | matn, sarlavhalar, suzuvchi pastki menyu |
| `cobalt` | `#3355FF` | asosiy tugmalar, hero kartalar, aktiv holatlar, grafiklar, yoqilgan toggle |
| `cobaltDeep` | `#1F36C7` | bosilgan holat, kobalt karta ichidagi halqa |
| `lavender` | `#E6E3FF` | ikkinchi darajali kartalar, chip'lar, input'lar |
| `coral` | `#FF7A5C` | aksent: so'rovlar, bugungi ustun, badge, bildirishnoma nuqtasi |
| `coralSoft` | `#FFE4DC` | iliq kartalar |
| `mint` | `#CFF3E3` | ijobiy kartalar (matni `#0E7A55`) |
| `crimson` | `#E11D48` | **faqat** "Bloklangan" va "Qulflash" uchun |
| `muted` | `#6B6E80` | yordamchi matn |
| `border` | `#ECE9E2` | kerak bo'lsa, ingichka chegara |

Qoida: har bir ekranda ink va oqdan tashqari **ko'pi bilan 3 ta rang**. Sariq, oltin rang, neon va qora fon ishlatilmaydi.

### 13.2 Tipografiya
- Sarlavhalar: **Satoshi** (Bold 700, Black 800). Matn: **Inter** (400, 500, 600). Ikkalasi `assets/fonts/` ga qo'shiladi (litsenziya fayllari bilan birga).
- Shkala:
  - `display` 56/60 (katta raqamlar, masalan "2 s 15 daq");
  - `h1` 32/38;
  - `h2` 26/32;
  - `h3` 20/26;
  - `body` 17/24;
  - `bodySmall` 15/22;
  - `caption` 13/18.
- Minimal matn o'lchami 15. Asosiy matn 17.

### 13.3 O'lchamlar
- Bo'shliqlar: 8 px grid. Tokenlar: 4, 8, 12, 16, 20, 24, 32, 40.
- Burchak radiuslari:
  - bento kartalar: 28–32;
  - oddiy kartalar va qatorlar: 20;
  - tugmalar: 20;
  - chip'lar: to'liq pill.
- Tugmalar: balandligi **58**, to'liq kenglikda.
- Toggle: 52×32. Bosiladigan joy kamida 48×48.
- Soya: juda yumshoq (`0 8 24 rgba(15,18,34,0.06)`) yoki umuman yo'q.

### 13.4 Komponentlar (`core/widgets/`)
| Komponent | Ko'rinishi |
|---|---|
| `HButton.primary/secondary/danger/text` | cobalt+oq / lavender+cobalt / crimson outline / text-link |
| `BentoCard(color, child)` | rangli to'ldirilgan katta karta |
| `StatRing(value, label)` | doira progress (cobalt karta ustida oq) |
| `ChildAvatarSwitcher` | yumaloq avatarlar, rangli doira, aktivida ink halqa, "+" |
| `AlertTile(type, severity, title, time)` | rangli doira ikonka, sarlavha, vaqt, chevron |
| `AppRuleTile(icon, label, usage, status, toggle)` | ilova qatori |
| `StatusChip(kind)` | `limit` (lavender), `blocked` (crimson-soft), `allowed` (mint) |
| `DayChips` | Du Se Ch Pa Ju Sh Ya, dumaloq |
| `TimeStepper` | katta "1:00 soat", yumaloq − / + tugmalar, preset chip'lar |
| `FloatingNavBar` | ink pill, 4 tab, aktiv tab ichida oq pill va cobalt ikonka |
| `PermissionStepTile` | raqam, nom, holat (✓ yoki "Yoqish" tugmasi) |
| `EmptyState(illustration, text, action)` | — |
| `PinPad` | 4–6 nuqta, katta raqamli klaviatura |

### 13.5 Logo
- Belgi: oq minimal **qalqon**, ichidagi bo'sh joy **bodom shaklidagi ko'zni** hosil qiladi, kichik **coral** qorachiq bilan. Ma'nosi: hushyorlik va himoya.
- Ilova ikonkalari:
  - `parent`: kobalt fon (`#3355FF`) va oq belgi;
  - `child`: **coral fon** va oq belgi, burchakda kichik "Kids" yozuvi.
  Shunda bitta oilada ikkala ilova bir-biridan oson ajraladi.
  Ota-ona ikonkasining yakuniy fon rangi hali tasdiqlanmagan (kobalt yoki ink). Hozircha kobalt ishlatiladi, ikonka faylini almashtirish oson bo'lsin.
- Wordmark: "Hushyor", Satoshi Bold, ink rangda, harflar orasi ozgina qisqartirilgan (−1%).
- Fayllar: `assets/brand/logo_mark.svg`, `logo_wordmark.svg`, `icon_parent.png` (1024), `icon_child.png` (1024). Dizayner fayllari kelguncha SVG placeholder yaratib qo'y.

### 13.6 Illyustratsiyalar
Yumshoq 3D (clay/glass) uslub: qalqon-ko'z, oy, kitob, oila, joylashuv pini, qulf, toj, maktab.
Fayllar `assets/illustrations/*.png` da saqlanadi. Hozircha placeholder (rangli doira ichida ikonka) ishlat, nomlarini esa yakuniy holatdagidek qo'y.

### 13.7 Ota-ona ilovasi ekranlari (matnlar o'zbekcha)
1. **Splash:** butun ekran kobalt, markazda oq qalqon-ko'z, ostida "Hushyor" va "Ongingiz o'zingizda qolsin".
2. **Xush kelibsiz:** lavender bento kartada illyustratsiya (ota-ona va o'smir, tepada qalqon-ko'z).
   - Sarlavha: "Telefon sizni emas — siz telefonni boshqaring".
   - Tugmalar: "Boshlash"; text-link "Hisobim bor".
3. ~~Rejim tanlash~~ — olib tashlangan: ilova faqat ota-ona uchun, "Boshlash" to'g'ridan-to'g'ri Telegram kirishga o'tadi.
4. **Telegram orqali kirish:**
   - katta Telegram ikonkasi, "Telegram orqali kiring";
   - izoh: "Parol kerak emas. Telegram'da botni oching va raqamingizni yuboring";
   - tugma: "Telegram orqali kirish".
   Holatlar: kutish ("Tasdiqlanmoqda…") va muddati o'tgan ("Qayta urinish").
5. **Farzandlar (birinchi marta):** bo'sh holat illyustratsiyasi → "Farzand qo'shish".
6. **Farzand qo'shish:** ism, tug'ilgan yil (picker), avatar tanlash (8 ta 3D avatar) → "Davom etish".
7. **Telefonni ulash:**
   - 3 qadam;
   - kobalt kartada "Ulash kodi" va ulkan "482 915" yozuvi, yonida oq QR;
   - teskari hisoblagich;
   - "Ulandi, davom etish" tugmasi (ulangandan keyin aktiv bo'ladi).
8. **Bosh sahifa** (bitta ekranga sig'adi, scroll yo'q):
   - yuqorida: logo, qo'ng'iroqcha (signallar soni), ota-ona avatari; farzand bir nechta bo'lsa — farzand tanlash segmenti;
   - "Ekran vaqti taqsimoti" kartasi: "Limit: 3 soat", soatlar bo'yicha ustunli grafik, pastida Ijtimoiy tarmoq · O'yinlar · Video yig'indilari;
   - ikki yarim karta: "Bugungi holat" (limit halqasi, "Normal — Limit doirasida") va "Eng ko'p ishlatilgan" (top-3 ilova, chiziqlar bilan);
   - 4 ta tezkor tugma: Ilovalar · Kun tartibi · Cheklovlar · Joylashuv.
9. **Signallar:**
   - filtr chip'lari: Barchasi · Muhim · Saytlar · Ilovalar · Joylashuv;
   - tepada coral karta: vaqt so'rovi ("Ruxsat berish" / "Rad etish");
   - ostida signallar ro'yxati.
10. **Ilovalar:**
    - qidiruv, ro'yxat;
    - ilova bosilganda bottom sheet: kunlik limit, preset'lar (30 daq, 1 soat, 2 soat, Cheksiz), kun chip'lari, "Saqlash", crimson link "Butunlay bloklash".
    - Tepada lavender karta "Qimor ilovalari avtomatik bloklanadi ✓".
11. **Kun tartibi:**
    - 3 ta bento karta: lavender "Uyqu vaqti", mint "Dars vaqti", coralSoft "Oila vaqti", har birida toggle;
    - "+ Yangi vaqt" tugmasi;
    - tahrirlash ekrani: vaqt tanlash, kunlar, ruxsat etilgan ilovalar.
12. **Sayt filtri:**
    - ikki katta toggle karta: "Kattalar uchun saytlar" va "Qimor va bukmeker saytlari";
    - "Xavfsiz qidiruv (Google, YouTube)" toggle;
    - "Qo'shimcha bloklash" va "Ruxsat berilgan saytlar" ro'yxatlari.
13. **Joylashuv:**
    - xarita (pastel uslub), farzand avatari pin sifatida (coral pulse bilan), "Maktab" kabi joylar kobalt punktir doira bilan;
    - bottom sheet: "Ali hozir: 145-maktab", "10 daqiqa oldin", mint chip "Maktabga 08:02 da keldi ✓";
    - tugmalar: "Tarix" va "Joylar".
14. **Joylashuv tarixi:**
    - sana tanlash (kunlar chip'i);
    - xaritada kun treki (kobalt chiziq);
    - ostida "Borgan joylari" ro'yxati: vaqt oralig'i, joy nomi yoki manzil, qancha turgani.
15. **Joylar:** ro'yxat va qo'shish. Xaritada pin bosiladi, radius slayder bilan, nom, "Kirganda/chiqqanda xabar berish".
16. **Himoya holati:**
    - katta 3D qalqon;
    - ruxsatlar ro'yxati (✓ yoki ⚠️), "Oxirgi aloqa: 2 daqiqa oldin", batareya;
    - "Ota-ona PIN kodi — O'zgartirish";
    - pastda "Qurilmani uzish".
17. **Sozlamalar:** profil (Telegram ismi va avatari), til (O'zbekcha/Русский), bildirishnomalar, yordam (Telegram support), "Chiqish", "Hisobni o'chirish".

**Pastki menyu (parent):** Bosh sahifa · Ilovalar · Statistika · Sozlamalar.
Signallarga qo'ng'iroqcha orqali; Kun tartibi, Cheklovlar va Joylashuvga bosh sahifadagi tezkor tugmalar orqali o'tiladi.

**Ilovalar bo'limi** — tepada ikki tab:
- *Ilovalar:* farzand tanlagich, "Bugungi ilovalar" kartasi (umumiy vaqt, limit foizi, soatlar grafigi), holat filtri (Barchasi / Ruxsat / Bloklangan), qidiruv, kategoriyalar (Ijtimoiy, O'yinlar, Video, Ta'lim), ilovalar ro'yxati (vaqt / limit, foiz, "Bloklangan" yoki "Ruxsat etilgan" — bosilsa almashadi, ⋮ — amallar), "Ilova qo'shish" va "Guruhlab boshqarish".
- *Farzandlar:* "Farzandlarim" kartalari (onlayn holati bilan), tanlangan farzandning bugungi faoliyati (ekran vaqti, kunlik limit, grafik, faol ilovalar / bloklangan urinishlar / qolgan vaqt), eng ko'p ishlatilgan ilovalar va tezkor amallar (Vaqtni to'xtatish, Kun tartibi, Ilovalarni boshqarish, Cheklovlar).

### 13.8 Farzand ilovasi ekranlari
Uslub ota-ona ilovasi bilan bir xil, faqat do'stonaroq: hero kartalar coral va lavender, illyustratsiyalar kattaroq. Pastki menyu yo'q.

1. **Ulanish:** "Ota-onang bergan kodni kirit", 6 ta katta katak, "QR orqali skanerlash". Ostida lavender info karta: "Bu telefon ota-ona nazoratida bo'ladi."
2. **Rozilik (oshkor qilish):** §14.2 matni. "Tushundim, davom etish" tugmasi.
3. **Ruxsatlar ustasi:** progress (4/7) va qadamlar ro'yxati (`PermissionStepTile`). Har bir qadamda:
   - qisqa tushuntirish ("Nega kerak?");
   - "Yoqish" tugmasi tegishli sozlamani ochadi;
   - ilovaga qaytilganda holat avtomatik tekshiriladi.
   Xiaomi, Oppo, Vivo, Realme va Huawei uchun qo'shimcha "Avtozapusk" qadami, rasmli yo'riqnoma bilan.
4. **Bosh sahifa:**
   - "Salom, Ali! 👋";
   - coral hero karta "Bugun qolgan vaqting — 45 daqiqa";
   - ilovalar bo'yicha qolgan limitlar ro'yxati;
   - lavender tugma "⏱ Ko'proq vaqt so'rash" (ilova va daqiqani tanlash: 15, 30, 60).
5. **Overlay "Vaqt tugadi":**
   - lavender fon, kulrang ilova ikonkasi va coral soat;
   - "Bugungi vaqt tugadi", "Instagram ertaga 00:00 da ochiladi";
   - tugmalar: "+30 daqiqa so'rash", "Bosh ekranga qaytish";
   - so'rov yuborilgandan keyin mint chip "So'rov yuborildi ✓".
6. **Overlay "Bloklangan" / "Telefon qulflangan":** shu uslubda. Qulflanganda "{vaqt} gacha" yozuvi.
7. **Overlay "Uyqu vaqti":** cobaltDeep → ink fon, 3D oy, katta soat, "Telefon 07:00 da ochiladi", "📞 Qo'ng'iroq" tugmasi.
8. **"Bu sayt bloklandi" toast/overlay:** qalqon ikonkasi va "Bu sayt sen uchun xavfli bo'lishi mumkin". Sayt nomi **ko'rsatilmaydi**.
9. **PIN oynasi:** oq bottom karta, "Ota-ona ruxsati kerak", 4 nuqta, raqamli klaviatura, "Bekor qilish". Ostida coral chip "Ota-onangizga xabar yuborildi".
10. **Uzildi:** "Qurilma uzildi. Ilovani o'chirishingiz mumkin."

---

## 14. Xavfsizlik, maxfiylik, Google Play talablari

### 14.1 Xavfsizlik
- Barcha trafik HTTPS orqali (prod'da Caddy avtomatik TLS beradi). Android'da cleartext faqat `debug` build'da yoqiladi.
- Tokenlar ochiq holda bazada saqlanmaydi, faqat SHA-256 xeshi. JWT secret kamida 64 bayt, `.env` dan olinadi.
- Rate limit (Redis):
  - `/auth/*`: daqiqasiga 10;
  - `/devices/pair`: daqiqasiga 5;
  - `/device/*`: qurilmaga daqiqasiga 120.
- Har bir so'rovda tekshiriladi: ota-ona faqat **o'z** farzandlari va qurilmalarini ko'ra oladi. Repository darajasida `parent_id` filtri majburiy.
- Loglarda token, telefon raqami va koordinatalar yozilmaydi (maskalanadi).
- Postgres va Redis tashqi portga ochilmaydi (prod).
- PIN: PBKDF2-SHA256, 200 000 iteratsiya, tasodifiy salt. Qurilmada tekshiriladi, noto'g'ri urinishlar hisoblanadi (5 tadan keyin 5 daqiqa kutish).

### 14.2 Farzandga oshkor qilish (child ilovasi, birinchi ekran)
> **Bu telefon ota-ona nazoratida**
> Hushyor Kids ota-onangizga quyidagilarni ko'rish va boshqarish imkonini beradi:
> • qaysi ilovalardan qancha foydalanayotganingiz va ilovalar uchun vaqt limitlari;
> • joylashuvingiz va borgan joylaringiz;
> • xavfli (kattalar uchun va qimor) saytlarni bloklash va bunday urinishlar haqida xabar.
> Ilova yozishmalaringizni, qo'ng'iroqlaringizni va rasmlaringizni **o'qimaydi**.
> Telefonda doim "Hushyor himoyasi faol" degan bildirishnoma turadi.

### 14.3 Google Play (child ilovasi uchun) — `docs/PLAY_COMPLIANCE.md` ga to'liq yoz
- Manifest: `<meta-data android:name="isMonitoringTool" android:value="child_monitoring" />`. Ilova tavsifi faqat ota-ona nazorati haqida bo'lsin, "josuslik" so'zi ishlatilmasin.
- **Accessibility API:**
  - deklaratsiya ("not an accessibility tool");
  - ilova ichida alohida oshkor qilish va rozilik ekrani;
  - do'kon listing'ida tushuntirish.
- **VpnService:** deklaratsiya, ruxsat etilgan foydalanish → **Parental control**. Alohida oshkor qilish ekrani.
- **Fondagi joylashuv:** deklaratsiya + video + oshkor qilish ekrani.
- **Ilovalar ro'yxati:** `QUERY_ALL_PACKAGES` **so'ralmaydi**. Buning o'rniga `<queries><intent><action MAIN/><category LAUNCHER/></intent></queries>` ishlatiladi.
- **Device admin:** faqat o'chirishdan himoya uchun. `removeActiveAdmin` "Qurilmani uzish" orqali ishlaydi.
- Doimiy bildirishnoma. Ilova ikonkasi yashirilmaydi.
- `READ_CALL_LOG`, `READ_SMS`, `RECORD_AUDIO`, `READ_CONTACTS` — **so'ralmaydi**.

### 14.4 Shaxsiy ma'lumotlar
- Saqlash muddatlari:
  - joylashuv: 30 kun (env orqali o'zgartiriladi);
  - hodisalar: 90 kun;
  - foydalanish statistikasi: 365 kun.
- "Hisobni o'chirish" bosilganda: foydalanuvchi, farzandlar va qurilmalar 30 kun ichida butunlay o'chiriladi (cron).
- Maxfiylik siyosati va foydalanish shartlari sahifalari (o'zbekcha va ruscha) prod'dan oldin tayyor bo'lishi kerak. Ilovada ularga havola bo'ladi.
- Ishga tushirishdan oldin O'zbekiston qonunchiligi (shaxsiy ma'lumotlar, voyaga yetmaganlar) bo'yicha yurist bilan maslahatlashish kerak. Bu kod vazifasi emas, lekin `README.md` dagi tekshiruv ro'yxatida turishi kerak.

---

## 15. Docker, muhit o'zgaruvchilari, CI

### 15.1 `infra/docker-compose.yml` (dev)
Servislar:
- `db`: `postgres:16-alpine`, volume `pgdata`, healthcheck `pg_isready`;
- `redis`: `redis:7-alpine`;
- `api`:
  - `backend/Dockerfile` asosida;
  - `uvicorn app.main:app --reload --host 0.0.0.0 --port 8000`;
  - ishga tushishda `alembic upgrade head`;
  - `depends_on` db va redis healthy bo'lishini kutadi;
  - port `8000:8000`;
- `worker`: `arq app.workers.settings.WorkerSettings`;
- `bot`: faqat dev'da, `BOT_MODE=polling` (`python -m app.bot.polling`).

`docker-compose.prod.yml`:
- `caddy`: 80 va 443 portlar, `Caddyfile` → `api:8000`, avtomatik TLS;
- `restart: unless-stopped`;
- `--reload` yo'q;
- Postgres va Redis portlari tashqariga ochilmaydi;
- bot webhook rejimida (alohida servis yo'q).

### 15.2 `backend/Dockerfile`
Multi-stage: `python:3.12-slim`, uv bilan `uv sync --frozen --no-dev`, root bo'lmagan foydalanuvchi, `HEALTHCHECK` → `/health`.

### 15.3 `.env.example`
```
APP_ENV=dev                         # dev | staging | prod
API_PUBLIC_URL=http://localhost:8000
DATABASE_URL=postgresql+asyncpg://hushyor:hushyor@db:5432/hushyor
REDIS_URL=redis://redis:6379/0
JWT_SECRET=change-me-64-bytes
JWT_ACCESS_TTL_MIN=15
JWT_REFRESH_TTL_DAYS=30
TELEGRAM_BOT_TOKEN=
TELEGRAM_BOT_USERNAME=HushyorBot
TELEGRAM_WEBHOOK_SECRET=change-me
BOT_MODE=polling                    # polling | webhook
FCM_PROJECT_ID=
GOOGLE_APPLICATION_CREDENTIALS=/run/secrets/fcm-service-account.json
FORCE_PLAN=premium                  # MVP: hamma Premium
LOCATION_RETENTION_DAYS=30
EVENT_RETENTION_DAYS=90
DEVICE_OFFLINE_MINUTES=60
BLOCKLIST_DIR=/data/blocklists
LOG_LEVEL=INFO
SENTRY_DSN=
TZ=UTC
# Phase 2
ANTHROPIC_API_KEY=
AI_MODEL=claude-opus-5-5
```
`.env` git'ga **hech qachon** qo'shilmaydi. `google-services.json` va FCM service account fayllari ham.

### 15.4 Makefile
`make up` · `make down` · `make logs` · `make migrate` · `make revision m="..."` · `make test` · `make lint` · `make fmt` · `make seed` (dev uchun: 1 ota-ona, 2 farzand va namunaviy ma'lumotlar)

### 15.5 CI (`.github/workflows/ci.yml`)
- backend: `uv sync`, `ruff check`, `ruff format --check`, `mypy`, `pytest` (Postgres va Redis service container sifatida);
- mobile: `flutter pub get`, `dart run build_runner build -d`, `flutter analyze`, `flutter test`;
- android: child flavor uchun `./gradlew :app:testChildDebugUnitTest` (Kotlin unit testlar).

### 15.6 Domen ro'yxatlari manbalari
- **Adult:** UT1 Blacklists (Université Toulouse Capitole), `adult` toifasi (CC BY-SA). Mashhur domenlarni ajratish uchun Tranco top-1M ro'yxati bilan kesishma olinadi.
- **Gambling:** UT1 `gambling` toifasi + **o'zimizning ro'yxat**: `backend/app/blocklists/gambling_uz.txt` (1xbet, mostbet, melbet, pin-up, betwinner, 22bet, linebet, parimatch va ularning `.uz`, `.com` va "zerkalo" variantlari).
- Har bir manbaning litsenziyasini `docs/DECISIONS.md` ga yoz. Litsenziyasi noaniq manbani ishlatma.

---

## 16. Ishni boshlash tartibi va bosqichlar

### 16.1 Birinchi qadamlar
1. `hushyor/` papkasida `git init`. `.gitignore` yarat: Python, Flutter, Android, `.env`, `*.jks`, `google-services.json`, `fcm-*.json`.
2. Backend skeleti:
   - `cd backend && uv init --app --python 3.12`;
   - §6.1 dagi bog'liqliklarni qo'sh;
   - §5 bo'yicha papkalarni yarat;
   - `/health` va `/ready` endpointlarini yoz.
3. `infra/docker-compose.yml`, `.env.example`, `Makefile` → `make up` bilan `/health` 200 qaytarishi kerak.
4. Flutter:
   - `D:\...\hushyor` papkasidan `flutter create --org uz.hushyor --project-name hushyor --platforms android mobile`;
   - flavor'larni sozla (§12.2);
   - ikkita kirish nuqtasini yarat;
   - `core/theme` va bir nechta asosiy komponentni (`HButton`, `BentoCard`, `FloatingNavBar`) yoz;
   - ikkala flavor bo'sh splash ekran bilan ishga tushishi kerak.
5. Bajarilgan ishni `README.md` ga qisqa qilib yoz: qanday ishga tushiriladi.

### 16.2 Bosqichlar (har birining "tayyor" mezoni bilan)

| # | Bosqich | Tayyor deganda nima tushuniladi |
|---|---|---|
| **M0** | Skelet, Docker, CI, dizayn tokenlari | `make up` ishlaydi, CI yashil, ikkala flavor ishga tushadi |
| **M1** | Telegram orqali kirish + farzandlar CRUD | Bot orqali kirish ishlaydi (dev'da polling), token yangilanadi, farzand qo'shiladi va tahrirlanadi. Testlar: auth flow, nonce tekshiruvi, egalik tekshiruvi |
| **M2** | Qurilmani ulash + ruxsatlar ustasi + heartbeat | Kod/QR bilan ulash ishlaydi, child barcha ruxsatlarni so'raydi, `protection` holati ota-onaga ko'rinadi, offline signali keladi |
| **M3** | Ilovalar ro'yxati, foydalanish statistikasi, limitlar, bloklash, kun tartibi, "hozir qulflash", vaqt so'rovlari | Limit tugaganda overlay chiqadi, uyqu vaqtida hammasi bloklanadi (telefon va SMS'dan tashqari), so'rov → ota-ona tasdig'i → vaqt qo'shiladi. `PolicyEngine` uchun unit testlar (yarim tundan o'tadigan jadval, override, always_allowed) |
| **M4** | Sayt filtri (DnsVpnService) + blocklist'lar + qimor ilovalarini aniqlash + signallar | Ro'yxatdagi saytlar ochilmaydi, ota-onaga push keladi (takrorlar birlashtirilgan), SafeSearch ishlaydi, 1xBet o'rnatilsa bloklanadi va signal keladi. `DnsPacket` va `DomainMatcher` uchun unit testlar |
| **M5** | Joylashuv: trek, tarix, tashriflar, joylar (geofence) | Xaritada hozirgi joy, kun treki va "borgan joylari" ko'rinadi, maktabga kirganda xabar keladi, eski ma'lumotlar o'chiriladi |
| **M6** | O'chirishdan himoya: PIN, SettingsGuard, Device admin, FCM probe, uzish | Sozlamalarda PIN so'raladi, urinish haqida signal keladi, ilova o'chirilsa "o'chirildi" signali keladi, "Qurilmani uzish" hammasini toza olib tashlaydi |
| **M7** | Sayqal: lokalizatsiya (uz/ru), bo'sh va xato holatlar, OEM testlari, Play deklaratsiyalari, release build | Samsung, Xiaomi va Pixel'da 48 soat uzluksiz test o'tadi, `docs/PLAY_COMPLIANCE.md` tayyor, imzolangan AAB'lar tayyor |

**Ish usuli:**
- bosqichlarni tartib bilan bajar, har bosqich oxirida qisqa xulosa yoz;
- har bosqichda backend endpointlari va testlari birinchi yoziladi, keyin mobil UI;
- foydalanuvchi build va testni ko'pincha o'zi qiladi, shuning uchun uzoq build'larni faqat zarur bo'lganda ishga tushir. Kod generatsiyasi (`build_runner`) va unit testlar bundan mustasno.

---

## 17. Keyingi bosqichlar (MVP'dan keyin)

### Phase 2 — Telegram AI signallari
- Child ilovasiga `NotificationListenerService` qo'shiladi (keyinchalik Accessibility orqali o'qish ham). U faqat `org.telegram.messenger` (va boshqa Telegram mijozlari) bildirishnomalarini o'qiydi.
- **Qurilmadagi tezkor filtr:** o'zbek (lotin va kirill), rus tillari va slang uchun kalit so'zlar ro'yxati. Mos kelmagan xabar **hech qayerga yuborilmaydi**.
- Mos kelsa, chatning oxirgi 10–20 ta xabaridan iborat qisqa parcha yuboriladi (ismlar "A" va "B" bilan almashtiriladi) → `POST /device/ai/classify`.
- Backend Anthropic Python SDK'ni chaqiradi:
  - model `AI_MODEL` (standart qiymati `claude-opus-5-5`);
  - structured outputs bilan `{category, severity, confidence, reason}` qaytadi;
  - tizim prompti keshlanadi;
  - `effort: "low"`.
  Kod yozishdan oldin Anthropic'ning joriy hujjatlarini tekshir (claude-api skill). `stop_reason == "refusal"` holatini ham qayta ishla.
- **Toifalar:**
  - jinsiy shantaj;
  - grooming;
  - o'z joniga qasd yoki o'ziga zarar;
  - tahdid va zo'ravonlik;
  - bulling;
  - giyohvand moddalar;
  - firibgarlik (drop-karta, SMS kod);
  - ekstremizm;
  - qimor.
- Yozishma matni serverda **saqlanmaydi**. Ota-onaga faqat bir qatorlik xulosa va "Nima qilish kerak?" yo'riqnomasi boradi.
- **Hayotiy xavf signallari** (o'z joniga qasd, grooming, shantaj) hech qachon pullik qilinmaydi.
- Farzand ilovasiga "Yordam" tugmasi qo'shiladi. U bolalar ishonch telefoni raqamini ko'rsatadi va ota-onaga **yuborilmaydi**.

### Phase 2 — Premium va to'lov
- Google Play Billing (ilova ichida obuna) va sayt orqali Click/Payme.
- Tariflar:
  - Bepul;
  - Premium: 29 900 so'm/oy yoki 249 000 so'm/yil;
  - 7 kunlik bepul sinov (karta so'ralmaydi).
- `entitlements` modulidagi cheklovlar shu bosqichda yoqiladi.
- Telegram orqali qo'ng'iroqlar (bildirishnoma asosida: kim bilan, qancha vaqt). Ixtiyoriy.

### Phase 3 — "Men uchun" rejimi
O'zini cheklash: ilova limitlari, scroll'dan oldin "to'xta va o'yla" ekrani, fokus vaqtlari, haftalik hisobot.
Qurilma o'z-o'zini boshqaradi. Ota-ona ham, PIN ham bo'lmaydi, lekin "qiyinlashtirilgan o'chirish" (taymer) bo'ladi.

---

## 18. Kod sifati qoidalari

1. **Toza kod:** kichik funksiyalar, aniq nomlar, bitta mas'uliyat, takrorlanish yo'q. "Sehrli" raqamlar konstantaga chiqariladi.
2. **Typing:** Python'da hamma joyda type hint bor va mypy o'tadi. Dart'da `strict-casts` va `strict-raw-types`. Kotlin'da `!!` ishlatilmaydi.
3. **Testlar:** yangi servis yoki endpoint yozilsa, kamida bitta "muvaffaqiyatli" va bitta "xato" testi bo'ladi. Quyidagilar sof va to'liq test qilinadi:
   - `PolicyEngine`, `DnsPacket`, `DomainMatcher` (Kotlin);
   - signal yaratish va takrorlarni birlashtirish (Python);
   - vaqt hisoblari (Asia/Tashkent, yarim tundan o'tish).
4. **Xavfsizlik:** sirlar kodda bo'lmaydi. Ota-onaning ma'lumotga egaligi har so'rovda tekshiriladi. Kiruvchi ma'lumotlar Pydantic orqali validatsiya qilinadi, uzunlik va diapazon cheklovlari bilan.
5. **Migratsiyalar:** har bir sxema o'zgarishi alohida Alembic revision. Migratsiyalar qaytariladigan bo'lsin (`downgrade` bilan).
6. **Lokalizatsiya:** foydalanuvchi ko'radigan har bir matn ARB'da (o'zbekcha va ruscha). Backend'dagi signal matnlari shablonlarda.
7. **Git:** kichik va mazmunli commit'lar (`feat(api): pairing code endpoint`). `main` ga to'g'ridan-to'g'ri yozilmaydi, ish branch'larda qilinadi.
8. **Hujjatlash:** muhim qaror `docs/DECISIONS.md` ga yoziladi. Har bosqich oxirida `README.md` yangilanadi.
9. **Ishonchsiz joylar:** Android OEM xatti-harakatlari turlicha. Har bir "hack" (masalan, sozlamalar ekranini aniqlash) alohida faylda bo'ladi, izohi bilan va qaysi qurilmada sinalgani yozilgan holda.
10. **Bu fayl ustun turadi:** kod va HUSHYOR.md bir-biriga zid bo'lsa, avval HUSHYOR.md'ni yangilab, keyin kodni o'zgartir.
