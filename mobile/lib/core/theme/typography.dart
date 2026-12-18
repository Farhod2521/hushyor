// AppTypography — shrift va matn shkalasi (HUSHYOR.md §13.2).
//
// Sarlavhalar: Inter Display, matn: Inter (assets/fonts/, OFL litsenziyasi).
// Spetsifikatsiyadagi Satoshi o'rniga: uning litsenziyasini tekshirmasdan
// shrift faylini repoga qo'shmadik. Almashtirish — bitta konstanta.
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';

abstract final class AppTypography {
  static const String fontFamilyDisplay = 'InterDisplay';
  static const String fontFamilyText = 'Inter';

  /// `display` 56/60 — katta raqamlar ("2 s 15 daq").
  static const TextStyle display = TextStyle(
    fontFamily: fontFamilyDisplay,
    letterSpacing: -1.8,
    fontSize: 56,
    height: 60 / 56,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );

  /// `h1` 32/38.
  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamilyDisplay,
    letterSpacing: -0.9,
    fontSize: 32,
    height: 38 / 32,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  /// `h2` 26/32.
  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamilyDisplay,
    letterSpacing: -0.6,
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  /// `h3` 20/26.
  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamilyDisplay,
    letterSpacing: -0.3,
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );

  /// `body` 17/24 — asosiy matn.
  static const TextStyle body = TextStyle(
    fontFamily: fontFamilyText,
    letterSpacing: -0.2,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
  );

  /// `bodySmall` 15/22 — minimal matn o'lchami 15.
  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamilyText,
    letterSpacing: -0.1,
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
  );

  /// `caption` 13/18.
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamilyText,
    letterSpacing: 0,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    color: AppColors.muted,
  );
}
