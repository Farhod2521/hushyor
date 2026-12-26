// Mavzu yig'ilmasi (HUSHYOR.md §13): "Soft Bento", yorug' va qorong'i.
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/typography.dart';

abstract final class AppTheme {
  /// Holat paneli belgilari: yorug' fonda to'q, qorong'ida oq.
  static SystemUiOverlayStyle get overlay => AppColors.isDark
      ? SystemUiOverlayStyle.light.copyWith(
          systemNavigationBarColor: AppColors.white,
          systemNavigationBarIconBrightness: Brightness.light,
        )
      : SystemUiOverlayStyle.dark.copyWith(
          systemNavigationBarColor: AppColors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        );

  /// Joriy [AppColors.isDark] bo'yicha mavzu.
  static ThemeData current() {
    final dark = AppColors.isDark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.cobalt,
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: AppColors.cobalt,
      secondary: AppColors.coral,
      surface: AppColors.white,
      error: AppColors.crimson,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.mist,
      fontFamily: AppTypography.fontFamilyText,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.mist,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.h3,
        iconTheme: IconThemeData(color: AppColors.ink),
      ),
      dividerTheme: DividerThemeData(color: AppColors.border, thickness: 1),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      // iOS uslubidagi o'tish: o'ngdan surilib kiradi.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        contentTextStyle: AppTypography.bodySmall.copyWith(
          color: AppColors.white,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
