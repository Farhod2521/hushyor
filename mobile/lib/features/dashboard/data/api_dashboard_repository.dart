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
              launches: (a['launches'] as num?)?.toInt() ?? 0,
              ruleMode: a['rule_mode'] as String?,
              ruleLimitMinutes: (a['rule_limit_minutes'] as num?)?.toInt(),
            ),
          ),
      ],
      newAlerts: (j['new_alerts'] as num?)?.toInt() ?? 0,
      protectionOk: device?['usage_permission'] == true,
      protectionPercent: device?['usage_permission'] == true ? 100 : 0,
      lastSeenMinutes: _minutesSince(device?['last_seen_at'] as String?),
      batteryPercent: (device?['battery_level'] as num?)?.toInt(),
      paired: device != null,
      deviceName: _deviceName(device),
      deviceModel: _deviceModel(device),
      androidSdk: (device?['os_version'] as num?)?.toInt(),
      launches: (j['launches'] as num?)?.toInt() ?? 0,
      firstUseHour: (j['first_use_hour'] as num?)?.toInt(),
      guardOn: device == null || device['accessibility'] == true,
      lockedUntil: DateTime.tryParse(j['locked_until'] as String? ?? ''),
    );
  }

  @override
  Future<void> lockNow(String childId, {int? minutes}) => _post(
    '/children/$childId/commands',
    {'type': 'lock_now', 'minutes': ?minutes},
  );

  @override
  Future<void> unlock(String childId) =>
      _post('/children/$childId/commands', {'type': 'unlock'});

  @override
  Future<List<TimeRequest>> timeRequests() async {
    try {
      final resp = await _api.dio.get<List<dynamic>>('/time-requests');
      return [
        for (final raw in resp.data!)
          (raw as Map<String, dynamic>).let(
            (r) => TimeRequest(
              id: r['id'] as String,
              childId: r['child_id'] as String,
              childName: r['child_name'] as String,
              minutes: (r['minutes'] as num).toInt(),
              appLabel: r['app_label'] as String?,
              iconBase64: r['icon_base64'] as String?,
            ),
          ),
      ];
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }

  @override
  Future<void> decideRequest(String requestId, {required bool approve}) =>
      _post('/time-requests/$requestId/${approve ? 'approve' : 'reject'}', {});

  Future<void> _post(String path, Map<String, Object?> body) async {
    try {
      await _api.dio.post<void>(path, data: body);
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }
}

/// "Xiaomi", "Samsung" — ishlab chiqaruvchi, bo'lmasa model.
String? _deviceName(Map<String, dynamic>? device) {
  final maker = (device?['manufacturer'] as String?)?.trim() ?? '';
  final model = (device?['model'] as String?)?.trim() ?? '';
  final name = maker.isNotEmpty ? maker : model;
  if (name.isEmpty) return null;
  return name[0].toUpperCase() + name.substring(1);
}

/// "Xiaomi 23090RA98G". Model ishlab chiqaruvchi bilan boshlansa,
/// takrorlanmaydi.
String? _deviceModel(Map<String, dynamic>? device) {
  final maker = _deviceName(device);
  final model = (device?['model'] as String?)?.trim() ?? '';
  if (maker == null) return null;
  if (model.isEmpty || model.toLowerCase().startsWith(maker.toLowerCase())) {
    return model.isEmpty ? maker : model;
  }
  return '$maker $model';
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
