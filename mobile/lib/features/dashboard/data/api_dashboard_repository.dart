// Haqiqiy ma'lumot: GET /children va GET /children/{id}/dashboard
// (HUSHYOR.md §8.3). Farzand telefoni sinxronlagan foydalanish vaqti.
import 'package:dio/dio.dart';

import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';

class ApiDashboardRepository implements DashboardRepository {
  const ApiDashboardRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<ChildProfile>> children() async {
    try {
      final resp = await _api.dio.get<List<dynamic>>('/children');
      return [
        for (final raw in resp.data ?? const <dynamic>[])
          _child(raw as Map<String, dynamic>),
      ];
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }

  ChildProfile _child(Map<String, dynamic> j) {
    final devices = (j['device_count'] as num?)?.toInt() ?? 0;
    return ChildProfile(
      id: j['id'] as String,
      name: j['name'] as String,
      avatar: j['avatar'] as String? ?? '',
      lastSeenMinutes: devices == 0
          ? null
          : _minutesSince(j['last_seen_at'] as String?) ?? 9999,
    );
  }

  @override
  Future<DashboardSummary> summary(String childId) async {
    try {
      final resp = await _api.dio.get<Map<String, dynamic>>(
        '/children/$childId/dashboard',
      );
      return _summary(resp.data!);
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }

  DashboardSummary _summary(Map<String, dynamic> j) {
    int min(dynamic seconds) => (((seconds as num?) ?? 0) / 60).round();

    final all = [
      for (final h in j['hours'] as List<dynamic>)
        (h as Map<String, dynamic>).let(
          (h) => HourUsage(
            hour: (h['hour'] as num).toInt(),
            social: min(h['social']),
            games: min(h['games']),
            video: min(h['video']),
            other: min(h['education']) + min(h['other']),
          ),
        ),
    ];
    // Grafik kamida 08:00–22:00 ni ko'rsatadi, undan tashqaridagi
    // foydalanish bo'lsa, oraliq kengayadi.
    final used = all.where((h) => h.total > 0).map((h) => h.hour).toList();
    final from = used.isEmpty ? 8 : (used.first < 8 ? used.first : 8);
    final to = used.isEmpty ? 22 : (used.last > 22 ? used.last : 22);
    final hours = all.where((h) => h.hour >= from && h.hour <= to).toList();

    final device = j['device'] as Map<String, dynamic>?;
    return DashboardSummary(
      hours: hours,
      limitMinutes: (j['limit_minutes'] as num?)?.toInt(),
      changePercent: (j['change_percent'] as num?)?.toInt(),
      topApps: [
        for (final a in j['top_apps'] as List<dynamic>)
          (a as Map<String, dynamic>).let(
            (a) => AppUsage(
              name: a['label'] as String,
              minutes: min(a['seconds']),
              packageName: a['package_name'] as String?,
              iconBase64: a['icon_base64'] as String?,
            ),
          ),
      ],
      newAlerts: (j['new_alerts'] as num?)?.toInt() ?? 0,
      protectionOk: device?['usage_permission'] == true,
      protectionPercent: device?['usage_permission'] == true ? 100 : 0,
      lastSeenMinutes: _minutesSince(device?['last_seen_at'] as String?),
      batteryPercent: (device?['battery_level'] as num?)?.toInt(),
      paired: device != null,
    );
  }

  @override
  Future<void> lockNow(String childId) async {
    // TODO(M4): POST /children/{id}/commands backend'da hali yo'q.
    throw ApiError(code: 'NOT_IMPLEMENTED');
  }
}

int? _minutesSince(String? iso) {
  if (iso == null) return null;
  final t = DateTime.tryParse(iso);
  if (t == null) return null;
  final m = DateTime.now().difference(t).inMinutes;
  return m < 0 ? 0 : m;
}

extension _Let<T> on T {
  R let<R>(R Function(T) f) => f(this);
}
