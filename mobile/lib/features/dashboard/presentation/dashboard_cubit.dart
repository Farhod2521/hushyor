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
  });

  final List<ChildProfile> children;
  final String selectedId;
  final DashboardSummary summary;

  /// Har bir farzandning bugungi ma'lumoti (bosh sahifa ro'yxati uchun).
  final Map<String, DashboardSummary> summaries;
  final bool summaryLoading;

  ChildProfile get selected => children.firstWhere((c) => c.id == selectedId);

  DashboardLoaded copyWith({
    String? selectedId,
    DashboardSummary? summary,
    bool? summaryLoading,
  }) => DashboardLoaded(
    children: children,
    selectedId: selectedId ?? this.selectedId,
    summary: summary ?? this.summary,
    summaries: summary == null
        ? summaries
        : {...summaries, selectedId ?? this.selectedId: summary},
    summaryLoading: summaryLoading ?? this.summaryLoading,
  );

  @override
  List<Object?> get props => [
    children,
    selectedId,
    summary,
    summaries,
    summaryLoading,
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
      final summaries = {for (final (i, c) in children.indexed) c.id: list[i]};
      emit(
        DashboardLoaded(
          children: children,
          selectedId: selectedId,
          summary: summaries[selectedId]!,
          summaries: summaries,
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

  Future<LockResult> lockNow() async {
    final s = state;
    if (s is! DashboardLoaded) return LockResult.failed;
    try {
      await _repo.lockNow(s.selectedId);
      return LockResult.sent;
    } on Exception {
      return LockResult.failed;
    }
  }
}
