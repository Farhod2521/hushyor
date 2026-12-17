# Google Play deklaratsiyalari — Hushyor Kids

Bu fayl Google Play Console'da so'raladigan javoblarning tayyor matnlarini saqlaydi (§14.3).

## 1. Monitoring tool deklaratsiyasi

Manifestda:
```xml
<meta-data android:name="isMonitoringTool" android:value="child_monitoring" />
```

## 2. Accessibility API deklaratsiyasi

**Ilova Accessibility API'dan qanday foydalanadi?**

Hushyor Kids — ota-ona nazorati ilovasi. Accessibility API faqat quyidagi maqsadlarda ishlatiladi:

1. Ota-ona tomonidan belgilangan vaqt limitlari bo'yicha ilovalar ishlatish vaqtini hisoblash va chegaralash.
2. Ota-ona tomonidan bloklangan ilovaning ekrani ustidan bloklash oynasini ko'rsatish.
3. Bola ilovani o'chirishga yoki himoya sozlamalarini o'chirishga urinsa, buni aniqlash va ota-onaga xabar berish.

Ilova Accessibility API orqali foydalanuvchi yozishmalarini, kiritilgan matnlarni, parollarni **o'qimaydi** va **saqlamaydi**.

**Ilova accessibility toolmi?** — No, not an accessibility tool.

## 3. VpnService deklaratsiyasi

**Ilova VPN'dan qanday foydalanadi?**

Hushyor Kids VPN vositasi (VpnService) faqat mahalliy DNS filtr sifatida ishlatiladi:

- Qurilmaning DNS so'rovlari yozuvlari tahlil qilinadi va kattalar uchun hamda qimor/bukmeker saytlar ota-ona tomonidan belgilangan qoidalar bo'yicha bloklanadi.
- Trafik hech qanday tashqi serverga yo'naltirilmaydi. Tarmoq foydalanuvchisi oqimi VPN orqali o'tmaydi.
- SafeSearch'ni majburiy qilish uchun Google/YouTube/Bing so'rovlari xavfsiz versiyalarga yo'naltiriladi.

**Ruxsat etilgan foydalanish toifasi:** Parental control / Ota-ona nazorati.

## 4. Fondagi joylashuv deklaratsiyasi

Hushyor Kids ota-ona tomonidan belgilangan oraliqlarda (standart: 5 daqiqa) farzand joylashuvini aniqlaydi:

- Maqsad: ota-ona farzand qayerdaligini ko'rish, xavfsiz joylar (uy, maktab) kirib-chiqqani haqida xabar olish.
- Joylashuv faqat ota-ona hisobiga yuboriladi va 30 kun saqlanadi.
- Farzand ilovaga kirganda shu haqida oshkor qilish ekrani ko'rsatiladi va rozilik so'raladi.

## 5. So'ralmaydigan ruxsatlar

`READ_CALL_LOG`, `READ_SMS`, `RECORD_AUDIO`, `READ_CONTACTS`, `QUERY_ALL_PACKAGES` — ishlatilmaydi.
Ilovalar ro'yxati `<queries><intent><action MAIN/><category LAUNCHER/></intent></queries>` orqali olinadi.
