// GET/POST/PATCH/DELETE /children/{id}/schedules (HUSHYOR.md §8.3).
import 'package:dio/dio.dart';

import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/features/schedules/domain/schedule.dart';

class ApiSchedulesRepository implements SchedulesRepository {
  const ApiSchedulesRepository(this._api);

  final ApiClient _api;

  static Schedule _parse(Map<String, dynamic> j) => Schedule(
    id: j['id'] as String,
    kind: ScheduleKind.values.asNameMap()[j['kind']] ?? ScheduleKind.custom,
    title: j['title'] as String,
    start: j['start'] as String,
    end: j['end'] as String,
    days: (j['days'] as num).toInt(),
    enabled: j['enabled'] == true,
    allowedPackages: (j['allowed_packages'] as List<dynamic>).cast<String>(),
  );

  @override
  Future<List<Schedule>> list(String childId) async {
    try {
      final r = await _api.dio.get<List<dynamic>>(
        '/children/$childId/schedules',
      );
      return [for (final j in r.data!) _parse(j as Map<String, dynamic>)];
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }

  @override
  Future<Schedule> save(String childId, Schedule s) async {
    final url = '/children/$childId/schedules';
    final body = {
      'title': s.title,
      'start': s.start,
      'end': s.end,
      'days': s.days,
      'enabled': s.enabled,
      'allowed_packages': s.allowedPackages,
    };
    try {
      final r = s.id == null
          ? await _api.dio.post<Map<String, dynamic>>(
              url,
              data: {...body, 'kind': s.kind.name},
            )
          : await _api.dio.patch<Map<String, dynamic>>(
              '$url/${s.id}',
              data: body,
            );
      return _parse(r.data!);
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }

  @override
  Future<void> delete(String childId, String scheduleId) async {
    try {
      await _api.dio.delete<void>('/children/$childId/schedules/$scheduleId');
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }
}
