// Bosh sahifa entity'lari va repository interfeysi (HUSHYOR.md §3.1.4, §8.3).
import 'package:equatable/equatable.dart';

class ChildProfile extends Equatable {
  const ChildProfile({
    required this.id,
    required this.name,
    required this.avatar,
    this.lastSeenMinutes,
  });

  final String id;
  final String name;

  /// Qurilma oxirgi marta qachon aloqada bo'lgan; 0..1 — onlayn,
  /// null — hali ulanmagan.
  final int? lastSeenMinutes;

  bool get isOnline => (lastSeenMinutes ?? 99) <= 1;

  /// Avatar kaliti ('boy', 'girl'...). Hozircha ismning bosh harfi ko'rinadi.
  final String avatar;

  @override
  List<Object?> get props => [id, name, avatar, lastSeenMinutes];
}

class AppUsage extends Equatable {
  const AppUsage({
    required this.name,
    required this.minutes,
    this.packageName,
    this.iconBase64,
  });

  final String name;
  final int minutes;
  final String? packageName;

  /// Farzand telefonidan kelgan PNG ikonka.
  final String? iconBase64;

  @override
  List<Object?> get props => [name, minutes, packageName, iconBase64];
}

/// Bir soat ichidagi ishlatish, daqiqada.
class HourUsage extends Equatable {
  const HourUsage({
    required this.hour,
    this.social = 0,
    this.games = 0,
    this.video = 0,
    this.other = 0,
  });

  final int hour;
  final int social;
  final int games;
  final int video;

  /// Ta'lim va boshqa ilovalar.
  final int other;

  int get total => social + games + video + other;

  @override
  List<Object?> get props => [hour, social, games, video, other];
}

/// GET /children/{id}/dashboard javobi.
class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.hours,
    required this.limitMinutes,
    required this.topApps,
    required this.newAlerts,
    required this.protectionOk,
    this.changePercent,
    this.sleepPercent,
    this.protectionPercent = 0,
    this.lastSeenMinutes,
    this.batteryPercent,
    this.place,
    this.bedtime,
    this.webFilterOn = false,
    this.isSample = false,
    this.paired = true,
  });

  final List<HourUsage> hours;

  /// null — limit qo'yilmagan.
  final int? limitMinutes;
  final List<AppUsage> topApps;
  final int newAlerts;
  final bool protectionOk;

  /// Kechagi kunga nisbatan o'zgarish.
  final int? changePercent;

  /// Uyqu tartibiga amal qilish, null — tartib yo'q.
  final int? sleepPercent;

  /// Berilgan ruxsatlar ulushi.
  final int protectionPercent;
  final int? lastSeenMinutes;
  final int? batteryPercent;
  final String? place;
  final String? bedtime;
  final bool webFilterOn;

  /// Namuna ma'lumot: ekranda shunday deb yozib qo'yiladi.
  final bool isSample;

  /// Farzandga telefon ulanganmi.
  final bool paired;

  int get socialMinutes => hours.fold(0, (s, h) => s + h.social);
  int get gamesMinutes => hours.fold(0, (s, h) => s + h.games);
  int get videoMinutes => hours.fold(0, (s, h) => s + h.video);
  int get otherMinutes => hours.fold(0, (s, h) => s + h.other);
  int get screenTimeMinutes =>
      socialMinutes + gamesMinutes + videoMinutes + otherMinutes;

  @override
  List<Object?> get props => [
    hours,
    limitMinutes,
    topApps,
    newAlerts,
    protectionOk,
    changePercent,
    sleepPercent,
    protectionPercent,
    lastSeenMinutes,
    batteryPercent,
    place,
    bedtime,
    webFilterOn,
    isSample,
    paired,
  ];
}

abstract interface class DashboardRepository {
  /// GET /children
  Future<List<ChildProfile>> children();

  /// GET /children/{id}/dashboard?day=bugun
  Future<DashboardSummary> summary(String childId);

  /// POST /children/{id}/commands {type: "lock_now"}
  Future<void> lockNow(String childId);
}
