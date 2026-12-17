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

  /// Yordamchi matn.
  static const Color muted = Color(0xFF6B6E80);

  /// Ingichka chegara.
  static const Color border = Color(0xFFECE9E2);
}
