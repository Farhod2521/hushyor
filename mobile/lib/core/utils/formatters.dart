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
  if (minutes >= 60 && minutes % 60 == 0) return '${minutes ~/ 60} soat';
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
String formatDay(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day}-${_months[d.month - 1]}';

/// "hozir", "2 daqiqa oldin", "3 soat oldin".
String formatAgo(int minutes) {
  if (minutes < 1) return 'hozir';
  if (minutes < 60) return '$minutes daqiqa oldin';
  if (minutes < 1440) return '${minutes ~/ 60} soat oldin';
  return '${minutes ~/ 1440} kun oldin';
}
