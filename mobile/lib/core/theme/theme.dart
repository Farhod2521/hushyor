// Mavzu yig'ilmasi (HUSHYOR.md §13): "Soft Bento", yorug' mavzu.
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/typography.dart';

abstract final class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.cobalt,
      primary: AppColors.cobalt,
      secondary: AppColors.coral,
      surface: AppColors.white,
      error: AppColors.crimson,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.pearl,
      fontFamily: AppTypography.fontFamilyText,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.pearl,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.h3,
        iconTheme: IconThemeData(color: AppColors.ink),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
      ),
      splashFactory: InkRipple.splashFactory,
    );
  }
}
