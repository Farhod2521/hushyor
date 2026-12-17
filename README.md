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
curl http://localhost:8000/health
```

- API: http://localhost:8000
- OpenAPI hujjati: http://localhost:8000/docs

## Mobil ilova

```bash
cd mobile
flutter pub get
flutter run --flavor parent -t lib/main_parent.dart --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
flutter run --flavor child  -t lib/main_child.dart  --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

⚠️ Windows'da Flutter buyruqlarini `D:\...` yo'lidan ishga tushir (HUSHYOR.md §12.2).

## Make buyruqlari

`make up` · `make down` · `make logs` · `make migrate` · `make revision m="..."` · `make test` · `make lint` · `make fmt`

## Holat

- [x] M0 — skelet, Docker, dizayn tokenlari
- [ ] M1 — Telegram kirish + farzandlar CRUD
- [ ] M2 — Qurilmani ulash
- [ ] M3 — Limitlar va bloklash
- [ ] M4 — Sayt filtri
- [ ] M5 — Joylashuv
- [ ] M6 — Himoya
- [ ] M7 — Sayqal

Texnik qarorlar jurnali: [docs/DECISIONS.md](docs/DECISIONS.md).

## Ishga tushirishdan oldin (biznes)

- [ ] Maxfiylik siyosati va foydalanish shartlari (uz/ru)
- [ ] O'zbekiston qonunchiligi (shaxsiy ma'lumotlar, voyaga yetmaganlar) bo'yicha yurist maslahati
- [ ] Google Play deklaratsiyalari (docs/PLAY_COMPLIANCE.md)
