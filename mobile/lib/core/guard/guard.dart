// Native himoya qismi bilan aloqa: MethodChannel "uz.hushyor/guard"
// (HUSHYOR.md §11.9). Telefon farzand qurilmasi sifatida ulanganda ishlaydi
// (faqat Android).
import 'package:flutter/services.dart';

class GuardStatus {
  const GuardStatus({
    required this.linked,
    required this.unlinked,
    required this.usageAccess,
    this.accessibility = false,
    this.lastSyncAt,
    this.lastError,
  });

  final bool linked;

  /// Server qurilmani tanimay qoldi (ota-ona uzdi).
  final bool unlinked;
  final bool usageAccess;

  /// "Hushyor himoyasi" (Maxsus imkoniyatlar) yoqilgan: bloklash ishlaydi.
  final bool accessibility;
  final DateTime? lastSyncAt;
  final String? lastError;
}

class TodayApp {
  const TodayApp({
    required this.packageName,
    required this.label,
    required this.seconds,
    required this.launches,
    this.iconBase64,
  });

  final String packageName;
  final String label;
  final int seconds;
  final int launches;
  final String? iconBase64;
}

class TodaySummary {
  const TodaySummary({required this.totalSeconds, required this.apps});

  final int totalSeconds;
  final List<TodayApp> apps;
}

class Guard {
  const Guard();

  static const _channel = MethodChannel('uz.hushyor/guard');

  Future<Map<String, Object?>> deviceInfo() async =>
      (await _channel.invokeMapMethod<String, Object?>('getDeviceInfo')) ??
      const {};

  Future<bool> hasUsageAccess() async =>
      await _channel.invokeMethod<bool>('hasUsageAccess') ?? false;

  Future<bool> openUsageAccessSettings() async =>
      await _channel.invokeMethod<bool>('openUsageAccessSettings') ?? false;

  Future<bool> hasAccessibility() async =>
      await _channel.invokeMethod<bool>('hasAccessibility') ?? false;

  Future<bool> openAccessibilitySettings() async =>
      await _channel.invokeMethod<bool>('openAccessibilitySettings') ?? false;

  /// Ilova ma'lumotlari sahifasi (Android 13+: "Cheklangan sozlamalarga
  /// ruxsat" shu yerda yoqiladi).
  Future<bool> openAppDetails() async =>
      await _channel.invokeMethod<bool>('openAppDetails') ?? false;

  /// Tokenni native qismga beradi va fon sinxronlashni yoqadi.
  Future<void> setCredentials({
    required String apiBaseUrl,
    required String deviceToken,
  }) => _channel.invokeMethod('setCredentials', {
    'apiBaseUrl': apiBaseUrl,
    'deviceToken': deviceToken,
  });

  Future<void> clearCredentials() => _channel.invokeMethod('clearCredentials');

  Future<void> startGuard() => _channel.invokeMethod('startGuard');

  Future<void> syncNow() => _channel.invokeMethod('syncNow');

  Future<GuardStatus> status() async {
    final m =
        await _channel.invokeMapMethod<String, Object?>('getStatus') ??
        const {};
    final last = (m['lastSyncAt'] as num?)?.toInt() ?? 0;
    return GuardStatus(
      linked: m['linked'] == true,
      unlinked: m['unlinked'] == true,
      usageAccess: m['usageAccess'] == true,
      accessibility: m['accessibility'] == true,
      lastSyncAt: last > 0 ? DateTime.fromMillisecondsSinceEpoch(last) : null,
      lastError: m['lastError'] as String?,
    );
  }

  Future<TodaySummary> todaySummary() async {
    final m =
        await _channel.invokeMapMethod<String, Object?>('getTodaySummary') ??
        const {};
    return TodaySummary(
      totalSeconds: (m['totalSeconds'] as num?)?.toInt() ?? 0,
      apps: [
        for (final raw in (m['apps'] as List<Object?>?) ?? const [])
          if (raw is Map)
            TodayApp(
              packageName: raw['package'] as String,
              label: raw['label'] as String,
              seconds: (raw['seconds'] as num).toInt(),
              launches: (raw['launches'] as num?)?.toInt() ?? 0,
              iconBase64: raw['iconBase64'] as String?,
            ),
      ],
    );
  }
}
