// Formatlash yordamchilari (HUSHYOR.md §12.3 core/utils).

/// Daqiqani "2 s 15 daq" ko'rinishiga o'tkazadi.
String formatMinutes(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m daq';
  if (m == 0) return '$h s';
  return '$h s $m daq';
}

/// Limitni "3 soat" yoki "1 s 30 daq" ko'rinishida yozadi.
String formatLimit(int minutes) {
  if (minutes % 60 == 0) return '${minutes ~/ 60} soat';
  return formatMinutes(minutes);
}
