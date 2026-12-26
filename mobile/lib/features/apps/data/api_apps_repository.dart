// Haqiqiy ma'lumot: GET /children/{id}/apps va
// PUT /children/{id}/apps/{package}/rule (HUSHYOR.md §8.3).
import 'package:dio/dio.dart';

import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/features/apps/domain/app_rule.dart';

class ApiAppsRepository implements AppsRepository {
  ApiAppsRepository(this._api);

  final ApiClient _api;

  /// Bloklash olib tashlanganda avvalgi limit qaytadi.
  final Map<String, int?> _limits = {};

  @override
  Future<AppsOverview> overview(String childId) async {
    try {
      final resp = await _api.dio.get<Map<String, dynamic>>(
        '/children/$childId/apps',
      );
      final data = resp.data!;
      final apps = <AppRule>[];
      for (final raw in data['apps'] as List<dynamic>) {
        final j = raw as Map<String, dynamic>;
        final pkg = j['package_name'] as String;
        final limit = (j['daily_limit_minutes'] as num?)?.toInt();
        _limits['$childId/$pkg'] = limit;
        apps.add(
          AppRule(
            name: j['label'] as String,
            packageName: pkg,
            category: _category(j['category'] as String?),
            minutes: (((j['seconds_today'] as num?) ?? 0) / 60).round(),
            limitMinutes: limit,
            blocked: j['mode'] == 'blocked',
            iconBase64: j['icon_base64'] as String?,
          ),
        );
      }
      return AppsOverview(
        apps: apps,
        blockedAttempts: (data['blocked_attempts'] as num?)?.toInt() ?? 0,
      );
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }

  @override
  Future<List<SiteVisit>> sites(String childId) async {
    try {
      final resp = await _api.dio.get<Map<String, dynamic>>(
        '/children/$childId/sites',
      );
      return [
        for (final raw in resp.data!['sites'] as List<dynamic>)
          if (raw is Map<String, dynamic>)
            SiteVisit(
              domain: raw['domain'] as String,
              visits: (raw['visits'] as num?)?.toInt() ?? 0,
              seconds: (raw['seconds'] as num?)?.toInt() ?? 0,
              browserLabel: raw['browser_label'] as String?,
              lastAt: DateTime.tryParse(
                raw['last_at'] as String? ?? '',
              )?.toLocal(),
            ),
      ];
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }

  @override
  Future<void> setBlocked(
    String childId,
    String packageName, {
    required bool blocked,
  }) => _putRule(
    childId,
    packageName,
    limit: _limits['$childId/$packageName'],
    blocked: blocked,
  );

  @override
  Future<void> setLimit(
    String childId,
    String packageName, {
    required int? minutes,
    required bool blocked,
  }) async {
    await _putRule(childId, packageName, limit: minutes, blocked: blocked);
    _limits['$childId/$packageName'] = minutes;
  }

  Future<void> _putRule(
    String childId,
    String packageName, {
    required int? limit,
    required bool blocked,
  }) async {
    final body = blocked
        ? {'mode': 'blocked', 'daily_limit_minutes': ?limit}
        : limit == null
        ? {'mode': 'allowed'}
        : {'mode': 'limited', 'daily_limit_minutes': limit};
    try {
      await _api.dio.put<void>(
        '/children/$childId/apps/${Uri.encodeComponent(packageName)}/rule',
        data: body,
      );
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }

  static AppCategory _category(String? c) => switch (c) {
    'social' => AppCategory.social,
    'games' => AppCategory.games,
    'video' => AppCategory.video,
    'education' => AppCategory.education,
    _ => AppCategory.other,
  };
}
