// Signallar: GET /alerts, POST /alerts/read-all (HUSHYOR.md §8.4).
import 'package:hushyor/core/network/api_client.dart';

enum AlertSeverity { info, important, urgent }

class ParentAlert {
  const ParentAlert({
    required this.id,
    required this.childName,
    required this.type,
    required this.severity,
    required this.at,
    required this.read,
    this.payload = const {},
  });

  final String id;
  final String childName;

  /// place_enter, place_exit, limit_reached, protection_disabled,
  /// device_offline
  final String type;
  final AlertSeverity severity;
  final DateTime at;
  final bool read;
  final Map<String, dynamic> payload;
}

class AlertsPageData {
  const AlertsPageData(this.items, this.nextCursor);

  final List<ParentAlert> items;
  final String? nextCursor;
}

abstract interface class AlertsRepository {
  Future<AlertsPageData> list({String? cursor});

  Future<void> readAll();
}

class ApiAlertsRepository implements AlertsRepository {
  const ApiAlertsRepository(this._api);

  final ApiClient _api;

  @override
  Future<AlertsPageData> list({String? cursor}) => _api.guarded(() async {
    final r = await _api.dio.get<Map<String, dynamic>>(
      '/alerts',
      queryParameters: {'cursor': ?cursor},
    );
    return AlertsPageData([
      for (final j
          in (r.data!['items'] as List<dynamic>).cast<Map<String, dynamic>>())
        ParentAlert(
          id: j['id'] as String,
          childName: j['child_name'] as String,
          type: j['type'] as String,
          severity:
              AlertSeverity.values.asNameMap()[j['severity']] ??
              AlertSeverity.info,
          at: DateTime.parse(j['occurred_at'] as String),
          read: j['read'] == true,
          payload: j['payload'] as Map<String, dynamic>,
        ),
    ], r.data!['next_cursor'] as String?);
  });

  @override
  Future<void> readAll() =>
      _api.guarded(() => _api.dio.post<void>('/alerts/read-all'));
}
