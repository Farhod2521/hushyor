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
    this.childName,
    this.childAvatar,
    this.batteryUnrestricted = true,
    this.location = LocationAccess.granted,
    this.restriction,
  });

  final bool linked;

  /// Server qurilmani tanimay qoldi (ota-ona uzdi).
  final bool unlinked;
  final bool usageAccess;

  /// "Hushyor himoyasi" (Maxsus imkoniyatlar) yoqilgan: bloklash ishlaydi.
  final bool accessibility;
  final DateTime? lastSyncAt;
  final String? lastError;

  /// Ota-ona qo'ygan ism va avatar (qoidalar bilan keladi).
  final String? childName;
  final String? childAvatar;

  /// Batareya tejash ilovani fonda to'xtatmaydi (cheklov olib tashlangan).
  final bool batteryUnrestricted;

  final LocationAccess location;

  /// Hozir butun telefonga amal qilayotgan cheklov; null — yo'q.
  final GuardRestriction? restriction;
}

/// Joylashuv ruxsati: yo'q, faqat ilova ochiq paytda, telefonda umuman
/// o'chirilgan yoki to'liq ("har doim").
enum LocationAccess { denied, foreground, off, granted }

/// Qulf ("lock") yoki kun tartibi ("sleep", "school", "family", "custom").
class GuardRestriction {
  const GuardRestriction({required this.kind, required this.until, this.title});

  final String kind;
  final String? title;
  final DateTime until;

  bool get isLock => kind == 'lock';
}

/// Shu telefondan yuborilgan "+vaqt" so'rovi.
class GuardTimeRequest {
  const GuardTimeRequest({
    required this.minutes,
    required this.status,
    this.label,
    this.approvedMinutes,
  });

  /// null — barcha ilovalar uchun.
  final String? label;
  final int minutes;
  final int? approvedMinutes;

  /// pending | approved | rejected | expired
  final String status;
}

class TodayApp {
  const TodayApp({
    required this.packageName,
    required this.label,
    required this.seconds,
    required this.launches,
    this.iconBase64,
    this.ruleMode,
    this.ruleLimitMinutes,
  });

  final String packageName;
  final String label;
  final int seconds;
  final int launches;
  final String? iconBase64;

  /// Ota-ona qoidasi: 'blocked', 'limited' yoki null (ruxsat etilgan).
  final String? ruleMode;
  final int? ruleLimitMinutes;
}

class TodaySummary {
  const TodaySummary({
    required this.totalSeconds,
    required this.apps,
    this.usageAccess = true,
    this.yesterdaySeconds,
    this.firstUseHour,
    this.manufacturer,
    this.model,
    this.sdk,
    this.battery,
  });

  final int totalSeconds;
  final List<TodayApp> apps;

  /// "Foydalanish ma'lumotlari"ga ruxsat berilganmi.
  final bool usageAccess;
  final int? yesterdaySeconds;

  /// Bugun telefon birinchi ishlatilgan soat (0–23).
  final int? firstUseHour;
  final String? manufacturer;
  final String? model;
  final int? sdk;
  final int? battery;

  int get launches => apps.fold(0, (n, a) => n + a.launches);

  /// Kechagiga nisbatan o'zgarish, foizda.
  int? get changePercent {
    final y = yesterdaySeconds;
    if (y == null || y < 60) return null;
    return ((totalSeconds - y) * 100 / y).round();
  }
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

  /// "Batareya cheklovini olib tashlash" tizim oynasi.
  Future<bool> requestIgnoreBatteryOptimizations() async =>
      await _channel.invokeMethod<bool>('requestIgnoreBatteryOptimizations') ??
      false;

  /// Joylashuv ruxsatining keyingi bosqichini so'raydi (yoki tizim
  /// sozlamasini ochadi).
  Future<bool> requestLocation() async =>
      await _channel.invokeMethod<bool>('requestLocation') ?? false;

  /// Shu telefonning oxirgi [days] kunlik ishlatilishi.
  Future<Map<String, Object?>> usageDays(int days) async =>
      await _channel.invokeMapMethod<String, Object?>('getUsageDays', {
        'days': days,
      }) ??
      const {};

  Future<void> clearCredentials() => _channel.invokeMethod('clearCredentials');

  Future<void> startGuard() => _channel.invokeMethod('startGuard');

  Future<void> syncNow() => _channel.invokeMethod('syncNow');

  Future<GuardStatus> status() async {
    final m =
        await _channel.invokeMapMethod<String, Object?>('getStatus') ??
        const {};
    final last = (m['lastSyncAt'] as num?)?.toInt() ?? 0;
    final r = m['restriction'] as Map<Object?, Object?>?;
    return GuardStatus(
      linked: m['linked'] == true,
      unlinked: m['unlinked'] == true,
      usageAccess: m['usageAccess'] == true,
      accessibility: m['accessibility'] == true,
      lastSyncAt: last > 0 ? DateTime.fromMillisecondsSinceEpoch(last) : null,
      lastError: m['lastError'] as String?,
      childName: m['childName'] as String?,
      childAvatar: m['childAvatar'] as String?,
      batteryUnrestricted: m['batteryUnrestricted'] != false,
      location:
          LocationAccess.values.asNameMap()[m['location']] ??
          LocationAccess.granted,
      restriction: r == null
          ? null
          : GuardRestriction(
              kind: r['kind']! as String,
              title: r['title'] as String?,
              until: DateTime.fromMillisecondsSinceEpoch(
                (r['until']! as num).toInt(),
              ),
            ),
    );
  }

  /// "+vaqt" so'rovi; [packageName] null — barcha ilovalar uchun.
  Future<void> requestExtraTime({required int minutes, String? packageName}) =>
      _channel.invokeMethod('requestExtraTime', {
        'package': packageName,
        'minutes': minutes,
      });

  /// Bugungi so'rovlar, yangisi birinchi.
  Future<List<GuardTimeRequest>> timeRequests() async => [
    for (final raw
        in await _channel.invokeListMethod<Object?>('getTimeRequests') ??
            const <Object?>[])
      if (raw is Map)
        GuardTimeRequest(
          label: raw['label'] as String?,
          minutes: (raw['minutes'] as num).toInt(),
          approvedMinutes: (raw['approvedMinutes'] as num?)?.toInt(),
          status: raw['status'] as String,
        ),
  ];

  /// [all] bo'lsa bugun ochilmagan ilovalar ham qaytadi.
  Future<TodaySummary> todaySummary({bool all = false}) async {
    final m =
        await _channel.invokeMapMethod<String, Object?>('getTodaySummary', {
          'all': all,
        }) ??
        const {};
    return TodaySummary(
      usageAccess: m['usageAccess'] != false,
      totalSeconds: (m['totalSeconds'] as num?)?.toInt() ?? 0,
      yesterdaySeconds: (m['yesterdaySeconds'] as num?)?.toInt(),
      firstUseHour: (m['firstUseHour'] as num?)?.toInt(),
      manufacturer: m['manufacturer'] as String?,
      model: m['model'] as String?,
      sdk: (m['sdk'] as num?)?.toInt(),
      battery: (m['battery'] as num?)?.toInt(),
      apps: [
        for (final raw in (m['apps'] as List<Object?>?) ?? const [])
          if (raw is Map)
            TodayApp(
              packageName: raw['package'] as String,
              label: raw['label'] as String,
              seconds: (raw['seconds'] as num).toInt(),
              launches: (raw['launches'] as num?)?.toInt() ?? 0,
              iconBase64: raw['iconBase64'] as String?,
              ruleMode: raw['ruleMode'] as String?,
              ruleLimitMinutes: (raw['ruleLimitMinutes'] as num?)?.toInt(),
            ),
      ],
    );
  }
}
