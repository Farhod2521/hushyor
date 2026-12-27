// /children/{id}/location/latest, /locations, /visits, /places (§8.3).
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/features/location/domain/location.dart';
import 'package:latlong2/latlong.dart';

typedef _Json = Map<String, dynamic>;

class ApiLocationRepository implements LocationRepository {
  const ApiLocationRepository(this._api);

  final ApiClient _api;

  static LatLng _position(_Json j) =>
      LatLng((j['lat'] as num).toDouble(), (j['lon'] as num).toDouble());

  static DateTime? _time(Object? iso) =>
      DateTime.tryParse(iso as String? ?? '');

  static TrackPoint _point(_Json j) => TrackPoint(
    at: DateTime.parse(j['recorded_at'] as String),
    position: _position(j),
    accuracy: (j['accuracy_m'] as num?)?.toDouble(),
  );

  static PlaceKind _kind(Object? name) =>
      PlaceKind.values.asNameMap()[name] ?? PlaceKind.other;

  static Place _place(_Json j) => Place(
    id: j['id'] as String,
    name: j['name'] as String,
    kind: _kind(j['kind']),
    position: _position(j),
    radius: (j['radius_m'] as num).toInt(),
    notifyEnter: j['notify_enter'] == true,
    notifyExit: j['notify_exit'] == true,
  );

  @override
  Future<ChildLocation> latest(String childId) => _api.guarded(() async {
    final r = await _api.dio.get<_Json>('/children/$childId/location/latest');
    final j = r.data!;
    final place = j['place'] as _Json?;
    return ChildLocation(
      paired: j['paired'] == true,
      permission: j['permission'] == true,
      point: j['point'] == null ? null : _point(j['point'] as _Json),
      battery: (j['battery'] as num?)?.toInt(),
      placeName: place?['name'] as String?,
      placeSince: _time(place?['since']),
    );
  });

  @override
  Future<List<TrackPoint>> track(String childId, DateTime day) => _api.guarded(
    () async {
      final r = await _api.dio.get<_Json>(
        '/children/$childId/locations',
        queryParameters: {'day': isoDay(day)},
      );
      return [
        for (final p in r.data!['points'] as List<dynamic>) _point(p as _Json),
      ];
    },
  );

  @override
  Future<List<Visit>> visits(String childId, DateTime day) => _api.guarded(
    () async {
      final r = await _api.dio.get<List<dynamic>>(
        '/children/$childId/visits',
        queryParameters: {'day': isoDay(day)},
      );
      return [
        for (final v in r.data!.cast<_Json>())
          Visit(
            position: _position(v),
            arrivedAt: DateTime.parse(v['arrived_at'] as String),
            leftAt: _time(v['left_at']),
            minutes: (v['minutes'] as num).toInt(),
            placeName: v['place_name'] as String?,
            placeKind: v['place_kind'] == null ? null : _kind(v['place_kind']),
          ),
      ];
    },
  );

  @override
  Future<List<Place>> places(String childId) => _api.guarded(() async {
    final r = await _api.dio.get<List<dynamic>>('/children/$childId/places');
    return [for (final p in r.data!) _place(p as _Json)];
  });

  @override
  Future<Place> savePlace(String childId, Place p) => _api.guarded(() async {
    final url = '/children/$childId/places';
    final body = {
      'name': p.name,
      'kind': p.kind.name,
      'lat': p.position.latitude,
      'lon': p.position.longitude,
      'radius_m': p.radius,
      'notify_enter': p.notifyEnter,
      'notify_exit': p.notifyExit,
    };
    final r = p.id == null
        ? await _api.dio.post<_Json>(url, data: body)
        : await _api.dio.patch<_Json>('$url/${p.id}', data: body);
    return _place(r.data!);
  });

  @override
  Future<void> deletePlace(String childId, String placeId) => _api.guarded(
    () => _api.dio.delete<void>('/children/$childId/places/$placeId'),
  );
}
