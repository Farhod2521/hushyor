# Hushyor

Ota-ona nazorati ilovasi — "Ongingiz o'zingizda qolsin".
To'liq spetsifikatsiya: [HUSHYOR.md](HUSHYOR.md).

## Ishga tushirish (backend)

Talablar: Docker Desktop, uv (https://docs.astral.sh/uv/).

```bash
# 1. Muhit faylini yaratish
cp infra/.env.example .env

# 2. Hammasini ko'tarish (db, redis, api, worker)
make up

# 3. Tekshirish
curl http://localhost:9000/health
```

- API: http://localhost:9000
- OpenAPI hujjati: http://localhost:9000/docs

## Serverga qo'yish

Bir marta: repo'ni klon qiling va kompyuterdagi `.env.prod` faylini serverdagi loyiha papkasiga `.env` nomi bilan ko'chiring. Keyin har safar:

```bash
git pull && sudo bash deploy.sh
```

Skript konteynerlarni (api, worker, bot, db, redis) ko'taradi, baza nusxasini `backups/` ga oladi, nginx va SSL'ni sozlaydi. Bot bitta token bilan faqat bitta joyda ishlaydi: server ishlayotganda kompyuterdagi botni to'xtating.

Loglar: `docker logs -f hushyor-api-1` (yoki `hushyor-bot-1`, `hushyor-worker-1`).

## Mobil ilova

```bash
cd mobile
flutter pub get
flutter run --flavor parent -t lib/main_parent.dart --dart-define=API_BASE_URL=http://10.0.2.2:9000/api/v1
```

⚠️ Windows'da Flutter buyruqlarini `D:\...` yo'lidan ishga tushir (HUSHYOR.md §12.2).

## Make buyruqlari

`make up` · `make down` · `make logs` · `make migrate` · `make revision m="..."` · `make test` · `make lint` · `make fmt`

## Holat

- [x] M0 — skelet, Docker, dizayn tokenlari
- [x] M1 — Telegram kirish + farzandlar CRUD
- [x] M2 — Qurilmani ulash
- [x] M3 — Limitlar va bloklash
- [ ] M4 — Sayt filtri
- [x] M5 — Joylashuv
- [ ] M6 — Himoya
- [ ] M7 — Sayqal

Texnik qarorlar jurnali: [docs/DECISIONS.md](docs/DECISIONS.md).

## Ishga tushirishdan oldin (biznes)

- [ ] Maxfiylik siyosati va foydalanish shartlari (uz/ru)
- [ ] O'zbekiston qonunchiligi (shaxsiy ma'lumotlar, voyaga yetmaganlar) bo'yicha yurist maslahati
- [ ] Google Play deklaratsiyalari (docs/PLAY_COMPLIANCE.md)
