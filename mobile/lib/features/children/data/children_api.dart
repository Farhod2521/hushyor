// Farzandning ulangan telefonlari (HUSHYOR.md §8.3).
import 'package:dio/dio.dart';

import 'package:hushyor/core/network/api_client.dart';

class ChildDevice {
  const ChildDevice({
    required this.id,
    required this.pairedAt,
    this.manufacturer,
    this.model,
    this.osVersion,
    this.appVersion,
    this.lastSeenAt,
    this.batteryLevel,
    this.isCharging,
    this.usagePermission,
    this.accessibility,
  });

  factory ChildDevice.fromJson(Map<String, dynamic> j) {
    final protection = j['protection'];
    return ChildDevice(
      id: j['id'] as String,
      manufacturer: j['manufacturer'] as String?,
      model: j['model'] as String?,
      osVersion: j['os_version'] as int?,
      appVersion: j['app_version'] as String?,
      pairedAt: DateTime.parse(j['paired_at'] as String).toLocal(),
      lastSeenAt: switch (j['last_seen_at']) {
        final String s => DateTime.parse(s).toLocal(),
        _ => null,
      },
      batteryLevel: j['battery_level'] as int?,
      isCharging: j['is_charging'] as bool?,
      usagePermission: protection is Map ? protection['usage'] as bool? : null,
    );
  }

  final String id;
  final String? manufacturer;
  final String? model;

  /// Android SDK raqami (masalan, 34).
  final int? osVersion;
  final String? appVersion;
  final DateTime pairedAt;
  final DateTime? lastSeenAt;
  final int? batteryLevel;
  final bool? isCharging;
  final bool? usagePermission;

  /// "Hushyor himoyasi" yoqilgan: bloklash va limitlar telefonda ishlaydi.
  final bool? accessibility;

  String get title {
    final maker = manufacturer?.trim() ?? '';
    final name = model?.trim() ?? '';
    if (name.isEmpty) return maker.isEmpty ? 'Android telefon' : maker;
    if (maker.isEmpty || name.toLowerCase().startsWith(maker.toLowerCase())) {
      return name;
    }
    return '${maker[0].toUpperCase()}${maker.substring(1)} $name';
  }
}

class ChildrenApi {
  const ChildrenApi(this._api);

  final ApiClient _api;

  /// GET /children/{id}/devices — faol (ulangan) telefonlar.
  Future<List<ChildDevice>> devices(String childId) => _call(() async {
    final resp = await _api.dio.get<List<dynamic>>(
      '/children/$childId/devices',
    );
    return [
      for (final d in resp.data ?? const <dynamic>[])
        ChildDevice.fromJson(d as Map<String, dynamic>),
    ];
  });

  /// DELETE /children/{id}/devices/{deviceId} — telefonni uzish.
  Future<void> unlink(String childId, String deviceId) => _call(() async {
    await _api.dio.delete<void>('/children/$childId/devices/$deviceId');
  });

  Future<T> _call<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }
}
