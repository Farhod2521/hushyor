// AppShadows — yumshoq soyalar (HUSHYOR.md §13.3).
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';

abstract final class AppShadows {
  /// Oq kartalar: 0 8 24 rgba(15,18,34,0.06). Qorong'i mavzuda — chuqurroq
  /// qora soya.
  static List<BoxShadow> get card => AppColors.isDark
      ? const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x0F0F1222),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ];

  /// Ko'k tugma ostidagi rangli nur.
  static const List<BoxShadow> brand = [
    BoxShadow(color: Color(0x4D1E5BFF), blurRadius: 20, offset: Offset(0, 8)),
  ];

  /// Suzuvchi menyu.
  static List<BoxShadow> get floating => [
    BoxShadow(
      color: AppColors.isDark
          ? const Color(0x66000000)
          : const Color(0x380F1222),
      blurRadius: 32,
      offset: const Offset(0, 14),
    ),
  ];
}
