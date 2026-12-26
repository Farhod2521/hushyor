// Farzand qurilmasidagi ilovalar va ularning qoidalari (HUSHYOR.md §8.3).
import 'package:equatable/equatable.dart';

enum AppCategory { social, games, video, education, other }

class AppRule extends Equatable {
  const AppRule({
    required this.name,
    required this.category,
    required this.minutes,
    String? packageName,
    this.limitMinutes,
    this.blocked = false,
    this.iconBase64,
  }) : packageName = packageName ?? name;

  final String name;

  /// Android paket nomi — qoida shu bo'yicha saqlanadi.
  final String packageName;

  /// Farzand telefonidan kelgan PNG ikonka (base64).
  final String? iconBase64;
  final AppCategory category;

  /// Bugun ishlatilgan vaqt, daqiqada.
  final int minutes;

  /// Kunlik limit; null — cheklovsiz.
  final int? limitMinutes;
  final bool blocked;

  /// Limitdan foizi; cheklovsiz ilovada kunlik umumiy vaqtga nisbatan emas,
  /// 2 soatlik shartli shkalaga nisbatan ko'rsatiladi.
  double get usage => minutes / (limitMinutes ?? 120);

  AppRule copyWith({bool? blocked}) => AppRule(
    name: name,
    packageName: packageName,
    category: category,
    minutes: minutes,
    limitMinutes: limitMinutes,
    blocked: blocked ?? this.blocked,
    iconBase64: iconBase64,
  );

  AppRule withLimit(int? minutes) => AppRule(
    name: name,
    packageName: packageName,
    category: category,
    minutes: this.minutes,
    limitMinutes: minutes,
    blocked: blocked,
    iconBase64: iconBase64,
  );

  @override
  List<Object?> get props => [
    name,
    packageName,
    category,
    minutes,
    limitMinutes,
    blocked,
    iconBase64,
  ];
}

class AppsOverview extends Equatable {
  const AppsOverview({required this.apps, required this.blockedAttempts});

  final List<AppRule> apps;

  /// Bugun bloklangan ilovani ochishga urinishlar soni.
  final int blockedAttempts;

  int get activeApps => apps.where((a) => a.minutes > 0).length;

  AppsOverview copyWith({List<AppRule>? apps}) =>
      AppsOverview(apps: apps ?? this.apps, blockedAttempts: blockedAttempts);

  @override
  List<Object?> get props => [apps, blockedAttempts];
}

/// Farzand brauzerda ochgan sayt (faqat domen).
class SiteVisit extends Equatable {
  const SiteVisit({
    required this.domain,
    required this.visits,
    required this.seconds,
    this.browserLabel,
    this.lastAt,
  });

  final String domain;
  final int visits;
  final int seconds;

  /// Qaysi brauzerda ochilgani ("Chrome").
  final String? browserLabel;
  final DateTime? lastAt;

  @override
  List<Object?> get props => [domain, visits, seconds, browserLabel, lastAt];
}

abstract interface class AppsRepository {
  /// GET /children/{id}/apps
  Future<AppsOverview> overview(String childId);

  /// GET /children/{id}/sites — bugun ochilgan saytlar (oxirgisi birinchi).
  Future<List<SiteVisit>> sites(String childId);

  /// PUT /children/{id}/apps/{package}/rule
  Future<void> setBlocked(
    String childId,
    String packageName, {
    required bool blocked,
  });

  /// Kunlik limit; null — cheklovsiz. Bloklangan ilova bloklanganicha qoladi.
  Future<void> setLimit(
    String childId,
    String packageName, {
    required int? minutes,
    required bool blocked,
  });
}
