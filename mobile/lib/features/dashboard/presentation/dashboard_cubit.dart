// Bosh sahifa cubit'i: loading / error / empty / loaded (HUSHYOR.md §12.4).
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:hushyor/features/dashboard/domain/dashboard.dart';

sealed class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardError extends DashboardState {
  const DashboardError();
}

/// Hali farzand qo'shilmagan (§13.7.5).
class DashboardEmpty extends DashboardState {
  const DashboardEmpty();
}

class DashboardLoaded extends DashboardState {
  const DashboardLoaded({
    required this.children,
    required this.selectedId,
    required this.summary,
    this.summaries = const {},
    this.summaryLoading = false,
    this.requests = const [],
  });

  final List<ChildProfile> children;
  final String selectedId;
  final DashboardSummary summary;

  /// Har bir farzandning bugungi ma'lumoti (bosh sahifa ro'yxati uchun).
  final Map<String, DashboardSummary> summaries;
  final bool summaryLoading;

  /// Farzandlarning javob kutayotgan "+vaqt" so'rovlari.
  final List<TimeRequest> requests;

  ChildProfile get selected => children.firstWhere((c) => c.id == selectedId);

  DashboardLoaded copyWith({
    String? selectedId,
    DashboardSummary? summary,
    bool? summaryLoading,
    List<TimeRequest>? requests,
  }) => DashboardLoaded(
    children: children,
    selectedId: selectedId ?? this.selectedId,
    summary: summary ?? this.summary,
    summaries: summary == null
        ? summaries
        : {...summaries, selectedId ?? this.selectedId: summary},
    summaryLoading: summaryLoading ?? this.summaryLoading,
    requests: requests ?? this.requests,
  );

  @override
  List<Object?> get props => [
    children,
    selectedId,
    summary,
    summaries,
    summaryLoading,
    requests,
  ];
}

enum LockResult { sent, failed }

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._repo) : super(const DashboardLoading());

  final DashboardRepository _repo;

  Future<void> load() async {
    final previous = state;
    if (previous is! DashboardLoaded) emit(const DashboardLoading());
    try {
      final children = await _repo.children();
      if (children.isEmpty) {
        emit(const DashboardEmpty());
        return;
      }
      final keep =
          previous is DashboardLoaded &&
          children.any((c) => c.id == previous.selectedId);
      final selectedId = keep ? previous.selectedId : children.first.id;
      // Har bir farzandning bugungi holati parallel yuklanadi.
      final list = await Future.wait(children.map((c) => _repo.summary(c.id)));
      final requests = await _requests(previous);
      final summaries = {for (final (i, c) in children.indexed) c.id: list[i]};
      emit(
        DashboardLoaded(
          children: children,
          selectedId: selectedId,
          summary: summaries[selectedId]!,
          summaries: summaries,
          requests: requests,
        ),
      );
    } on Exception {
      if (previous is! DashboardLoaded) emit(const DashboardError());
    }
  }

  Future<void> selectChild(String id) async {
    final s = state;
    if (s is! DashboardLoaded || s.selectedId == id) return;
    final cached = s.summaries[id];
    if (cached != null) {
      emit(s.copyWith(selectedId: id, summary: cached));
    } else {
      emit(s.copyWith(selectedId: id, summaryLoading: true));
    }
    try {
      final summary = await _repo.summary(id);
      final now = state;
      if (now is DashboardLoaded && now.selectedId == id) {
        emit(now.copyWith(summary: summary, summaryLoading: false));
      }
    } on Exception {
      emit(const DashboardError());
    }
  }

  /// So'rovlar yuklanmasa ham bosh sahifa ochiladi: oldingilari qoladi.
  Future<List<TimeRequest>> _requests(DashboardState previous) async {
    try {
      return await _repo.timeRequests();
    } on Exception {
      return previous is DashboardLoaded ? previous.requests : const [];
    }
  }

  /// [childId] berilmasa — tanlangan farzand.
  Future<LockResult> lockNow({String? childId, int? minutes}) =>
      _command(childId, (id) => _repo.lockNow(id, minutes: minutes));

  Future<LockResult> unlock(String childId) => _command(childId, _repo.unlock);

  Future<LockResult> _command(
    String? childId,
    Future<void> Function(String id) send,
  ) async {
    final s = state;
    if (s is! DashboardLoaded) return LockResult.failed;
    try {
      await send(childId ?? s.selectedId);
    } on Exception {
      return LockResult.failed;
    }
    await load();
    return LockResult.sent;
  }

  Future<bool> decideRequest(String id, {required bool approve}) async {
    var ok = true;
    try {
      await _repo.decideRequest(id, approve: approve);
    } on Exception {
      ok = false;
    }
    final s = state;
    if (ok && s is DashboardLoaded) {
      emit(
        s.copyWith(
          requests: [
            for (final r in s.requests)
              if (r.id != id) r,
          ],
        ),
      );
    }
    // Xato bo'lsa ham: so'rov eskirgan yoki boshqa telefonda hal qilingan.
    await load();
    return ok;
  }
}
