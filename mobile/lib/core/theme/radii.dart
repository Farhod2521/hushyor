// AppRadii — burchak radiuslari (HUSHYOR.md §13.3).
import 'package:flutter/material.dart';

abstract final class AppRadii {
  /// Bento kartalar: 28–32.
  static const double bento = 30;

  /// Oddiy kartalar va qatorlar.
  static const double card = 20;

  /// Tugmalar.
  static const double button = 20;

  /// Chip'lar: to'liq pill.
  static const BorderRadius pill = BorderRadius.all(
    Radius.circular(999),
  );

  static const BorderRadius bentoAll = BorderRadius.all(
    Radius.circular(bento),
  );
  static const BorderRadius cardAll = BorderRadius.all(
    Radius.circular(card),
  );
  static const BorderRadius buttonAll = BorderRadius.all(
    Radius.circular(button),
  );
}
