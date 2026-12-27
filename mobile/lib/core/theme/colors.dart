// AppColors — dizayn tizimi ranglari (HUSHYOR.md §13.1).
//
// Ranglar faqat shu tokenlar orqali ishlatiladi; widget'larda
// qattiq (hardcoded) rang yozish taqiqlanadi (§12.4). Har bir token
// yorug' va qorong'i mavzu uchun alohida qiymatga ega.
import 'package:flutter/material.dart';

abstract final class AppColors {
  /// Qorong'i mavzu yoqilganmi: `AppSettings` o'rnatadi, ranglar shunga
  /// qarab tanlanadi.
  static bool isDark = false;

  /// Rangli fon (ko'k tugma, gradient karta) ustidagi matn va belgilar:
  /// ikkala mavzuda ham oq.
  static const Color onBrand = Color(0xFFFFFFFF);

  /// Sahifa tepasidagi to'q ko'k panel: ikkala mavzuda bir xil.
  static const Color navy = Color(0xFF0A1840);

  /// Pastdan chiqadigan oyna ortidagi parda: tungi rejimda ham qoraytiradi.
  static const Color scrim = Color(0x8C050B1E);
  static const Color navyLight = Color(0xFF14307E);

  /// To'q panel ustidagi yordamchi matn va grafik.
  static const Color onNavySoft = Color(0xFFB9C6EC);
  static const Color onNavyBlue = Color(0xFF6E9BFF);

  /// Oq fon ustidagi brend belgilari (ilova ikonkalari foni).
  static const Color paper = Color(0xFFFFFFFF);

  /// Bo'luvchi chiziqlar, nuqtalar, bo'sh o'lchagich bo'laklari.
  static Color get divider =>
      isDark ? const Color(0xFF39425A) : const Color(0xFFC9D2EC);

  /// To'q sariq ogohlantirish foni ("Oz qoldi").
  static Color get warnSoft =>
      isDark ? const Color(0xFF3A2A14) : const Color(0xFFFFF3E3);

  /// Ogohlantirish matni ([warnSoft] ustida o'qiladi).
  static Color get warnText =>
      isDark ? const Color(0xFFFFB057) : const Color(0xFFA85400);

  /// Kartalar chegarasi: qorong'i mavzuda soya ko'rinmagani uchun ingichka
  /// yorug' chiziq, yorug' mavzuda — yo'q.
  static Color get cardBorder =>
      isDark ? const Color(0x12FFFFFF) : const Color(0x00FFFFFF);

  /// Oq kartadagi och ko'k gradient oxiri.
  static Color get tintBlue =>
      isDark ? const Color(0xFF1C2742) : const Color(0xFFF1F5FF);

  /// Ilova foni.
  static Color get pearl =>
      isDark ? const Color(0xFF0A0E17) : const Color(0xFFF5F4F0);

  /// Neytral kartalar, ro'yxat qatorlari.
  static Color get white =>
      isDark ? const Color(0xFF161C2A) : const Color(0xFFFFFFFF);

  /// Matn, sarlavhalar, suzuvchi pastki menyu.
  static Color get ink =>
      isDark ? const Color(0xFFF2F4FA) : const Color(0xFF0F1222);

  /// Asosiy tugmalar, hero kartalar, aktiv holatlar.
  static Color get cobalt =>
      isDark ? const Color(0xFF6680FF) : const Color(0xFF3355FF);

  /// Bosilgan holat, kobalt karta ichidagi halqa.
  static Color get cobaltDeep =>
      isDark ? const Color(0xFF4A63E8) : const Color(0xFF1F36C7);

  /// Ikkinchi darajali kartalar, chip'lar, input'lar.
  static Color get lavender =>
      isDark ? const Color(0xFF242845) : const Color(0xFFE6E3FF);

  /// Aksent: so'rovlar, bugungi ustun, badge.
  static Color get coral =>
      isDark ? const Color(0xFFFF8A70) : const Color(0xFFFF7A5C);

  /// Iliq kartalar.
  static Color get coralSoft =>
      isDark ? const Color(0xFF3A2622) : const Color(0xFFFFE4DC);

  /// Ijobiy kartalar (matni mintText).
  static Color get mint =>
      isDark ? const Color(0xFF173A2D) : const Color(0xFFCFF3E3);

  /// Ijobiy kartalar ichidagi matn.
  static Color get mintText =>
      isDark ? const Color(0xFF4ADE9A) : const Color(0xFF0E7A55);

  /// Faqat "Bloklangan" va "Qulflash" uchun.
  static Color get crimson =>
      isDark ? const Color(0xFFF43F5E) : const Color(0xFFE11D48);

  /// crimson-soft: "Himoya to'liq emas" chip'i, `blocked` status foni.
  static Color get crimsonSoft =>
      isDark ? const Color(0xFF3B1820) : const Color(0xFFFDE2E7);

  /// Yordamchi matn.
  static Color get muted =>
      isDark ? const Color(0xFF7F879C) : const Color(0xFF6B6E80);

  /// Ingichka chegara.
  static Color get border =>
      isDark ? const Color(0xFF242B3B) : const Color(0xFFECE9E2);

  // --- Brend (splash / onboarding, rasmlar/1page, 2page) ---

  /// Splash va gradient tugmalarning yorqin ko'ki (gradient boshi).
  static Color get brandBlue =>
      isDark ? const Color(0xFF4D7CFF) : const Color(0xFF1E5BFF);

  /// Gradient oxiri — chuqur ko'k.
  static Color get brandBlueDeep =>
      isDark ? const Color(0xFF2A55E6) : const Color(0xFF0B35D1);

  /// Onboarding ekran foni — juda och ko'kish oq.
  static Color get mist =>
      isDark ? const Color(0xFF0A0E17) : const Color(0xFFF1F3FC);

  /// Onboarding fonidagi to'lqin shakllari.
  static Color get mistWave =>
      isDark ? const Color(0xFF141B2B) : const Color(0xFFDDE5FB);

  /// Ikkinchi darajali tugma foni (onboarding "Hisobim bor").
  static Color get periwinkle =>
      isDark ? const Color(0xFF1F2A48) : const Color(0xFFDDE3FA);

  /// Ikkinchi darajali tugma matni ([periwinkle] ustida).
  static Color get onPeriwinkle =>
      isDark ? const Color(0xFFA9C0FF) : const Color(0xFF0B35D1);

  /// Splash progress-bar izi.
  static Color get whiteTrack =>
      isDark ? const Color(0x40FFFFFF) : const Color(0x40FFFFFF);

  /// Ink'ning yumshoq varianti — subtitle matni.
  static Color get slate =>
      isDark ? const Color(0xFFA9B0C3) : const Color(0xFF4B4F63);

  // --- iOS uslubidagi oq kartalar (bosh sahifa) ---

  /// mist fonidagi ingichka chiziqlar, grafik to'ri, bo'sh izlar.
  static Color get hairline =>
      isDark ? const Color(0xFF252C3D) : const Color(0xFFE6E9F4);

  /// Segment boshqaruvi foni.
  static Color get segment =>
      isDark ? const Color(0xFF20283A) : const Color(0xFFE3E6F1);

  /// Segmentning tanlangan bo'lagi.
  static Color get segmentOn =>
      isDark ? const Color(0xFF3A4766) : const Color(0xFFFFFFFF);

  /// Grafik kategoriyalari: ijtimoiy tarmoq, o'yin, video.
  static Color get chartSocial =>
      isDark ? const Color(0xFF4D7CFF) : const Color(0xFF2460FF);
  static Color get chartGames =>
      isDark ? const Color(0xFF22C4D8) : const Color(0xFF0FB5C9);
  static Color get chartVideo =>
      isDark ? const Color(0xFFFF9A2E) : const Color(0xFFF98A0C);

  /// Ta'lim va boshqa ilovalar.
  static Color get chartOther =>
      isDark ? const Color(0xFF5C6478) : const Color(0xFFA9B1C7);

  /// Himoya halqasi va qalqoni.
  static Color get green =>
      isDark ? const Color(0xFF3CCB74) : const Color(0xFF2FB463);
  static Color get greenSoft =>
      isDark ? const Color(0xFF122A1C) : const Color(0xFFE9F8EF);
}
