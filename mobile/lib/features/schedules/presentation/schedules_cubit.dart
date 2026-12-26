// Kun tartibi cubit'i: ro'yxat, yoqish/o'chirish, saqlash, o'chirib tashlash.
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/features/schedules/domain/schedule.dart';

sealed class SchedulesState extends Equatable {
  const SchedulesState();

  @override
  List<Object?> get props => [];
}

class SchedulesLoading extends SchedulesState {
  const SchedulesLoading();
}

class SchedulesError extends SchedulesState {
  const SchedulesError();
}

class SchedulesLoaded extends SchedulesState {
  const SchedulesLoaded(this.saved);

  final List<Schedule> saved;

  /// Uyqu, dars va oila doim ko'rinadi: serverda bo'lmasa — o'chiq andoza.
  List<Schedule> get visible => [
    for (final preset in presets)
      if (!saved.any((s) => s.kind == preset.kind)) preset,
    ...saved,
  ]..sort((a, b) => a.kind.index.compareTo(b.kind.index));

  static List<Schedule> get presets => [
    Schedule(
      kind: ScheduleKind.sleep,
      title: 'Uyqu vaqti'.tr,
      start: '22:00',
      end: '07:00',
      enabled: false,
    ),
    Schedule(
      kind: ScheduleKind.school,
      title: 'Dars vaqti'.tr,
      start: '08:00',
      end: '13:00',
      // Dushanba–shanba.
      days: 63,
      enabled: false,
    ),
    Schedule(
      kind: ScheduleKind.family,
      title: 'Oila vaqti'.tr,
      start: '19:00',
      end: '20:00',
      enabled: false,
    ),
  ];

  @override
  List<Object?> get props => [saved];
}

class SchedulesCubit extends Cubit<SchedulesState> {
  SchedulesCubit(this._repo, this.childId) : super(const SchedulesLoading());

  final SchedulesRepository _repo;
  final String childId;

  /// Yaratilayotgan andozalar: tez ikki marta bosilsa, ikkitasi yaratilmaydi.
  final Set<ScheduleKind> _creating = {};

  Future<void> load() async {
    if (state is! SchedulesLoaded) emit(const SchedulesLoading());
    try {
      final rows = await _repo.list(childId);
      if (!isClosed) emit(SchedulesLoaded(rows));
    } on Exception {
      if (!isClosed && state is! SchedulesLoaded) emit(const SchedulesError());
    }
  }

  Future<bool> save(Schedule s) async {
    final isNew = s.id == null;
    if (isNew && !_creating.add(s.kind)) return true;
    try {
      final saved = await _repo.save(childId, s);
      final now = state;
      if (!isClosed && now is SchedulesLoaded) {
        emit(
          SchedulesLoaded([
            for (final x in now.saved)
              if (x.id == saved.id) saved else x,
            if (isNew) saved,
          ]),
        );
      }
      return true;
    } on Exception {
      return false;
    } finally {
      if (isNew) _creating.remove(s.kind);
    }
  }

  Future<bool> delete(Schedule s) async {
    final id = s.id;
    if (id == null) return true;
    try {
      await _repo.delete(childId, id);
      final now = state;
      if (!isClosed && now is SchedulesLoaded) {
        emit(SchedulesLoaded(now.saved.where((x) => x.id != id).toList()));
      }
      return true;
    } on Exception {
      return false;
    }
  }
}
