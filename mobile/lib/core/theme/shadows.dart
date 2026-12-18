// AppShadows — yumshoq soyalar (HUSHYOR.md §13.3).
import 'package:flutter/material.dart';

abstract final class AppShadows {
  /// Oq kartalar: 0 8 24 rgba(15,18,34,0.06).
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0F0F1222),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];

  /// Ko'k tugma ostidagi rangli nur.
  static const List<BoxShadow> brand = [
    BoxShadow(
      color: Color(0x4D1E5BFF),
      blurRadius: 20,
      offset: Offset(0, 8),
    ),
  ];

  /// Suzuvchi menyu.
  static const List<BoxShadow> floating = [
    BoxShadow(
      color: Color(0x380F1222),
      blurRadius: 32,
      offset: Offset(0, 14),
    ),
  ];
}
