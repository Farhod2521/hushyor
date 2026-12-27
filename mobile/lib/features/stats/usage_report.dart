// Hafta va oy statistikasi: GET /children/{id}/usage yoki shu telefonning
// o'zidan (farzand telefonida).
import 'package:hushyor/core/guard/guard.dart';
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/core/utils/formatters.dart';

/// Daqiqada.
class UsageDay {
  const UsageDay({
    required this.day,
    this.social = 0,
    this.games = 0,
    this.video = 0,
    this.other = 0,
  });

  final DateTime day;
  final int social;
  final int games;
  final int video;
  final int other;

  int get total => social + games + video + other;
}

class UsageApp {
  const UsageApp({required this.label, required this.minutes, this.iconBase64});

  final String label;
  final int minutes;
  final String? iconBase64;
}

class UsageReport {
  const UsageReport({
    required this.days,
    required this.apps,
    this.previousMinutes = 0,
    this.byCategory = true,
  });

  final List<UsageDay> days;
  final List<UsageApp> apps;

  /// Oldingi xuddi shuncha kun; 0 — solishtirib bo'lmaydi.
  final int previousMinutes;

  /// Farzand telefonining o'zida ilova turlari ma'lum emas.
  final bool byCategory;

  int get total => days.fold(0, (n, d) => n + d.total);

  /// Faqat ma'lumot bor kunlar bo'yicha: yangi ulangan telefonda ham to'g'ri.
  int get average {
    final used = days.where((d) => d.total > 0).length;
    return used == 0 ? 0 : (total / used).round();
  }

  int? get changePercent => previousMinutes < 5
      ? null
      : ((total - previousMinutes) * 100 / previousMinutes).round();
}

int _minutes(Object? seconds) => (((seconds as num?) ?? 0) / 60).round();

/// Oxirgi [days] kun, bugun bilan.
typedef UsageLoader = Future<UsageReport> Function(int days);

UsageLoader apiUsage(ApiClient api, String childId) =>
    (days) => api.guarded(() async {
      final to = tashkentToday();
      final from = DateTime(to.year, to.month, to.day - days + 1);
      final r = await api.dio.get<Map<String, dynamic>>(
        '/children/$childId/usage',
        queryParameters: {'from': isoDay(from), 'to': isoDay(to)},
      );
      final j = r.data!;
      return UsageReport(
        previousMinutes: _minutes(j['previous_seconds']),
        days: [
          for (final d
              in (j['days'] as List<dynamic>).cast<Map<String, dynamic>>())
            UsageDay(
              day: DateTime.parse(d['day'] as String),
              social: _minutes(d['social']),
              games: _minutes(d['games']),
              video: _minutes(d['video']),
              other: _minutes((d['education'] as num) + (d['other'] as num)),
            ),
        ],
        apps: [
          for (final a
              in (j['apps'] as List<dynamic>).cast<Map<String, dynamic>>())
            UsageApp(
              label: a['label'] as String,
              minutes: _minutes(a['seconds']),
              iconBase64: a['icon_base64'] as String?,
            ),
        ],
      );
    });

/// Shu telefonning o'zi; ruxsat bo'lmasa bo'sh hisobot.
Future<UsageReport> ownUsage(int days) async {
  final m = await const Guard().usageDays(days);
  return UsageReport(
    byCategory: false,
    days: [
      for (final d in (m['days'] as List<Object?>?) ?? const [])
        if (d is Map)
          UsageDay(
            day: DateTime.parse(d['day'] as String),
            other: _minutes(d['seconds']),
          ),
    ],
    apps: [
      for (final a in (m['apps'] as List<Object?>?) ?? const [])
        if (a is Map && (a['seconds'] as num) >= 60)
          UsageApp(
            label: a['label'] as String,
            minutes: _minutes(a['seconds']),
            iconBase64: a['iconBase64'] as String?,
          ),
    ],
  );
}
