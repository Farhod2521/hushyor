// AppColors — dizayn tizimi ranglari (HUSHYOR.md §13.1).
//
// Ranglar faqat shu tokentlar orqali ishlatiladi; widget'larda
// qattiq (hardcoded) rang yozish taqiqlanadi (§12.4).
import 'package:flutter/material.dart';

abstract final class AppColors {
  /// Ilova foni.
  static const Color pearl = Color(0xFFF5F4F0);

  /// Neytral kartalar, ro'yxat qatorlari.
  static const Color white = Color(0xFFFFFFFF);

  /// Matn, sarlavhalar, suzuvchi pastki menyu.
  static const Color ink = Color(0xFF0F1222);

  /// Asosiy tugmalar, hero kartalar, aktiv holatlar.
  static const Color cobalt = Color(0xFF3355FF);

  /// Bosilgan holat, kobalt karta ichidagi halqa.
  static const Color cobaltDeep = Color(0xFF1F36C7);

  /// Ikkinchi darajali kartalar, chip'lar, input'lar.
  static const Color lavender = Color(0xFFE6E3FF);

  /// Aksent: so'rovlar, bugungi ustun, badge.
  static const Color coral = Color(0xFFFF7A5C);

  /// Iliq kartalar.
  static const Color coralSoft = Color(0xFFFFE4DC);

  /// Ijobiy kartalar (matni mintText).
  static const Color mint = Color(0xFFCFF3E3);

  /// Ijobiy kartalar ichidagi matn.
  static const Color mintText = Color(0xFF0E7A55);

  /// Faqat "Bloklangan" va "Qulflash" uchun.
  static const Color crimson = Color(0xFFE11D48);

  /// crimson-soft: "Himoya to'liq emas" chip'i, `blocked` status foni.
  static const Color crimsonSoft = Color(0xFFFDE2E7);

  /// Yordamchi matn.
  static const Color muted = Color(0xFF6B6E80);

  /// Ingichka chegara.
  static const Color border = Color(0xFFECE9E2);

  // --- Brend (splash / onboarding, rasmlar/1page, 2page) ---

  /// Splash va gradient tugmalarning yorqin ko'ki (gradient boshi).
  static const Color brandBlue = Color(0xFF1E5BFF);

  /// Gradient oxiri — chuqur ko'k.
  static const Color brandBlueDeep = Color(0xFF0B35D1);

  /// Onboarding ekran foni — juda och ko'kish oq.
  static const Color mist = Color(0xFFF1F3FC);

  /// Onboarding fonidagi to'lqin shakllari.
  static const Color mistWave = Color(0xFFDDE5FB);

  /// Ikkinchi darajali tugma foni (onboarding "Hisobim bor").
  static const Color periwinkle = Color(0xFFDDE3FA);

  /// Splash progress-bar izi.
  static const Color whiteTrack = Color(0x40FFFFFF);

  /// Ink'ning yumshoq varianti — subtitle matni.
  static const Color slate = Color(0xFF4B4F63);

  // --- iOS uslubidagi oq kartalar (bosh sahifa) ---

  /// mist fonidagi ingichka chiziqlar, grafik to'ri, bo'sh izlar.
  static const Color hairline = Color(0xFFE6E9F4);

  /// Segment boshqaruvi foni.
  static const Color segment = Color(0xFFE3E6F1);

  /// Grafik kategoriyalari: ijtimoiy tarmoq, o'yin, video.
  static const Color chartSocial = Color(0xFF2460FF);
  static const Color chartGames = Color(0xFF0FB5C9);
  static const Color chartVideo = Color(0xFFF98A0C);

  /// Ta'lim va boshqa ilovalar.
  static const Color chartOther = Color(0xFFA9B1C7);

  /// Himoya halqasi va qalqoni.
  static const Color green = Color(0xFF2FB463);
  static const Color greenSoft = Color(0xFFE9F8EF);
}
