// Formatlash yordamchilari (HUSHYOR.md §12.3 core/utils).
import 'package:hushyor/core/l10n/l10n.dart';

/// Daqiqani "2 s 15 daq" ko'rinishiga o'tkazadi.
String formatMinutes(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return trf('{0} daq', [m]);
  if (m == 0) return trf('{0} s', [h]);
  return trf('{0} s {1} daq', [h, m]);
}

/// Daqiqani to'liq yozadi: "3 soat 25 daqiqa".
String formatMinutesLong(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return trf('{0} daqiqa', [m]);
  if (m == 0) return trf('{0} soat', [h]);
  return trf('{0} soat {1} daqiqa', [h, m]);
}

/// Toshkent soati: "07:05". Qoidalar Toshkent vaqtida ishlaydi, shuning uchun
/// telefonning vaqt mintaqasi olinmaydi (UTC+5, yozgi vaqt yo'q).
String formatClock(DateTime t) {
  final l = t.toUtc().add(const Duration(hours: 5));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.hour)}:${two(l.minute)}';
}

/// Shu paytdagi Toshkent kuni (soatsiz).
DateTime tashkentDay(DateTime t) {
  final l = t.toUtc().add(const Duration(hours: 5));
  return DateTime(l.year, l.month, l.day);
}

DateTime tashkentToday() => tashkentDay(DateTime.now());

/// API uchun: "2026-12-26".
String isoDay(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}

/// Android SDK raqamidan versiya nomi: 34 → "Android 14".
String? androidVersionName(int? sdk) => switch (sdk) {
  null => null,
  >= 36 => 'Android 16',
  35 => 'Android 15',
  34 => 'Android 14',
  33 => 'Android 13',
  32 || 31 => 'Android 12',
  30 => 'Android 11',
  29 => 'Android 10',
  28 => 'Android 9',
  27 || 26 => 'Android 8',
  _ => 'Android (SDK $sdk)',
};

/// Limitni "3 soat" yoki "1 s 30 daq" ko'rinishida yozadi.
String formatLimit(int minutes) {
  if (minutes >= 60 && minutes % 60 == 0) {
    return trf('{0} soat', [minutes ~/ 60]);
  }
  return formatMinutes(minutes);
}

const _weekdays = [
  'Dushanba',
  'Seshanba',
  'Chorshanba',
  'Payshanba',
  'Juma',
  'Shanba',
  'Yakshanba',
];
const _months = [
  'yanvar',
  'fevral',
  'mart',
  'aprel',
  'may',
  'iyun',
  'iyul',
  'avgust',
  'sentabr',
  'oktabr',
  'noyabr',
  'dekabr',
];

/// "Payshanba, 17-dekabr".
String formatDay(DateTime d) => trf('{0}, {1}-{2}', [
  _weekdays[d.weekday - 1].tr,
  d.day,
  _months[d.month - 1].tr,
]);

/// "17-dekabr".
String formatDayShort(DateTime d) =>
    trf('{0}-{1}', [d.day, _months[d.month - 1].tr]);

/// "Du", "Se".
String formatWeekdayShort(DateTime d) =>
    const ['Du', 'Se', 'Ch', 'Pa', 'Ju', 'Sh', 'Ya'][d.weekday - 1].tr;

/// "hozir", "2 daqiqa oldin", "3 soat oldin".
String formatAgo(int minutes) {
  if (minutes < 1) return 'hozir'.tr;
  if (minutes < 60) return trf('{0} daqiqa oldin', [minutes]);
  if (minutes < 1440) return trf('{0} soat oldin', [minutes ~/ 60]);
  return trf('{0} kun oldin', [minutes ~/ 1440]);
}
