# Hushyor — texnik qarorlar jurnali

Yangi qaror qabul qilinganda bu yerga yozing: sana, qaror, sabab.

| Sana | Qaror | Sabab |
|---|---|---|
| 2026-12-17 | `pyproject.toml` da `package = false` (uv ilovani paket sifatida build qilmaydi) | `app/` ildizda turadi, `src/` sxemasi HUSHYOR.md §5 ga mos kelmaydi |
| 2026-12-17 | UT1 Blacklists (Université Toulouse Capitole) adult/gambling toifalari — CC BY-SA 4.0 | §15.6 |
| 2026-12-17 | Tranco top-1M — o'z litsenziyasi (ilmiy maqsadlarda bepul, CC BY 4.0'ga o'xshash shartlar; foydalanishda ko'rsatiladi) | §15.6 mashhur domenlarni ajratish |
| 2026-12-17 | Dev'da API host porti **9000** (`9000:8000`) | Windows'da 8000 Hyper-V tomonidan band (excluded port range 7952–8051); konteyner ichida 8000 qoladi |
| 2026-12-26 | Tashriflar alohida jadvalda saqlanmaydi, so'rov paytida nuqtalardan hisoblanadi | Kechikib kelgan nuqtalarda ham doim to'g'ri, qo'shimcha worker kerak emas |
| 2026-12-26 | Signallar push o'rniga Telegram bot orqali yuboriladi | Firebase hali ulanmagan, ota-onada bot allaqachon bor |
| 2026-12-26 | Signal matni bazada saqlanmaydi, faqat turi va ma'lumoti (`type`, `payload`) | Ilova va bot har biri o'z tilida chiqaradi |
| 2026-12-26 | Xarita — OpenStreetMap (`flutter_map`), manzil nomi aniqlanmaydi | Kalit va to'lov kerak emas, farzand koordinatasi manzil xizmatlariga yuborilmaydi. OSM serveri faqat yengil yuklama uchun: foydalanuvchi ko'paysa `--dart-define=MAP_TILE_URL=...` bilan almashtiriladi |
| 2026-12-27 | Joylashuv 5 daqiqada bir tejamkor rejimda, 15 daqiqa jimlikda bir marta GPS | Google joylashuv aniqligi o'chiq telefonda tejamkor rejim nuqta bermaydi (emulyatorda aniqlandi) |
| 2026-12-27 | Bosh sahifa savolga javob bilan boshlanadi ("Hammasi joyida" yoki nechta farzandga e'tibor kerak), tezkor amallar farzand kartasida | Ota-ona ilovani shu savol bilan ochadi; avval tepani rasm va umumiy o'lchagich egallardi |
| 2026-12-27 | Uslub: to'q ko'k sarlavha, oq kartalar, chiziqli belgilar, tanishuvda haqiqiy foto; multfilm rasmlar, 3D belgilar va emoji yo'q | Ilovani asosan kattalar ishlatadi |
| 2026-12-27 | Release yig'ma manzil berilmasa `https://hushyor.servisai.uz/api/v1` ga ulanadi | Do'konga emulyator manzili bilan chiqib ketmasin |
