// AppTypography — shrift va matn shkalasi (HUSHYOR.md §13.2).
//
// Sarlavhalar: Satoshi. Matn: Inter. Ikkalasi assets/fonts/ da
// (litsenziya fayllari bilan). Fontlar qo'shilguncha tizim shrifti ishlatiladi.
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';

abstract final class AppTypography {
  static const String fontFamilyDisplay = 'Satoshi';
  static const String fontFamilyText = 'Inter';

  /// `display` 56/60 — katta raqamlar ("2 s 15 daq").
  static const TextStyle display = TextStyle(
    fontSize: 56,
    height: 60 / 56,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );

  /// `h1` 32/38.
  static const TextStyle h1 = TextStyle(
    fontSize: 32,
    height: 38 / 32,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  /// `h2` 26/32.
  static const TextStyle h2 = TextStyle(
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  /// `h3` 20/26.
  static const TextStyle h3 = TextStyle(
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );

  /// `body` 17/24 — asosiy matn.
  static const TextStyle body = TextStyle(
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
  );

  /// `bodySmall` 15/22 — minimal matn o'lchami 15.
  static const TextStyle bodySmall = TextStyle(
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
  );

  /// `caption` 13/18.
  static const TextStyle caption = TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    color: AppColors.muted,
  );
}
