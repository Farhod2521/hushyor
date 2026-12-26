// Kun tartibi: uyqu, dars, oila va boshqa vaqtlar (HUSHYOR.md §3.1.7, §8.3).
import 'package:equatable/equatable.dart';

enum ScheduleKind { sleep, school, family, custom }

class Schedule extends Equatable {
  const Schedule({
    required this.kind,
    required this.title,
    required this.start,
    required this.end,
    this.id,
    this.days = everyDay,
    this.enabled = true,
    this.allowedPackages = const [],
  });

  static const everyDay = 127;

  /// null — hali serverda yaratilmagan (tayyor andoza).
  final String? id;
  final ScheduleKind kind;
  final String title;

  /// "HH:MM". [end] kichikroq bo'lsa, vaqt yarim tundan o'tadi.
  final String start;
  final String end;

  /// Bitmask: Dushanba = 1 … Yakshanba = 64.
  final int days;
  final bool enabled;

  /// Shu vaqtda ham ochiladigan ilovalar (telefon va SMS doim ochiq).
  final List<String> allowedPackages;

  bool onDay(int index) => days & (1 << index) != 0;

  Schedule copyWith({
    String? id,
    String? title,
    String? start,
    String? end,
    int? days,
    bool? enabled,
    List<String>? allowedPackages,
  }) => Schedule(
    id: id ?? this.id,
    kind: kind,
    title: title ?? this.title,
    start: start ?? this.start,
    end: end ?? this.end,
    days: days ?? this.days,
    enabled: enabled ?? this.enabled,
    allowedPackages: allowedPackages ?? this.allowedPackages,
  );

  @override
  List<Object?> get props => [
    id,
    kind,
    title,
    start,
    end,
    days,
    enabled,
    allowedPackages,
  ];
}

abstract interface class SchedulesRepository {
  /// GET /children/{id}/schedules
  Future<List<Schedule>> list(String childId);

  /// POST (id yo'q bo'lsa) yoki PATCH /children/{id}/schedules/{sid}
  Future<Schedule> save(String childId, Schedule schedule);

  /// DELETE /children/{id}/schedules/{sid}
  Future<void> delete(String childId, String scheduleId);
}
