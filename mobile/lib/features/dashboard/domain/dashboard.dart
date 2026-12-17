// Bosh sahifa entity'lari va repository interfeysi (HUSHYOR.md §3.1.4, §8.3).
import 'package:equatable/equatable.dart';

class ChildProfile extends Equatable {
  const ChildProfile({
    required this.id,
    required this.name,
    required this.avatar,
  });

  final String id;
  final String name;

  /// Avatar kaliti (8 ta 3D avatar keladi, hozircha emoji): 'boy', 'girl'...
  final String avatar;

  @override
  List<Object?> get props => [id, name, avatar];
}

class TopApp extends Equatable {
  const TopApp({required this.name, required this.minutes});

  final String name;
  final int minutes;

  @override
  List<Object?> get props => [name, minutes];
}

/// GET /children/{id}/dashboard javobi.
class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.screenTimeMinutes,
    required this.limitMinutes,
    required this.topApp,
    required this.newAlerts,
    required this.protectionOk,
  });

  final int screenTimeMinutes;

  /// null — limit qo'yilmagan.
  final int? limitMinutes;
  final TopApp? topApp;
  final int newAlerts;
  final bool protectionOk;

  @override
  List<Object?> get props =>
      [screenTimeMinutes, limitMinutes, topApp, newAlerts, protectionOk];
}

abstract interface class DashboardRepository {
  /// GET /children
  Future<List<ChildProfile>> children();

  /// GET /children/{id}/dashboard?day=bugun
  Future<DashboardSummary> summary(String childId);

  /// POST /children/{id}/commands {type: "lock_now"}
  Future<void> lockNow(String childId);
}
