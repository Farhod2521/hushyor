// Ilovalar bo'limi cubit'i: tanlangan farzand ilovalari va bloklash.
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:hushyor/features/apps/domain/app_rule.dart';

sealed class AppsState extends Equatable {
  const AppsState();

  @override
  List<Object?> get props => [];
}

class AppsLoading extends AppsState {
  const AppsLoading();
}

class AppsError extends AppsState {
  const AppsError();
}

class AppsLoaded extends AppsState {
  const AppsLoaded({required this.childId, required this.overview});

  final String childId;
  final AppsOverview overview;

  @override
  List<Object?> get props => [childId, overview];
}

class AppsCubit extends Cubit<AppsState> {
  AppsCubit(this._repo) : super(const AppsLoading());

  final AppsRepository _repo;
  String? _childId;

  Future<void> load(String childId) async {
    _childId = childId;
    if (state is! AppsLoaded) emit(const AppsLoading());
    try {
      final overview = await _repo.overview(childId);
      if (_childId == childId) {
        emit(AppsLoaded(childId: childId, overview: overview));
      }
    } on Exception {
      emit(const AppsError());
    }
  }

  /// Ekranda darhol o'zgaradi, xato bo'lsa ortga qaytadi.
  Future<bool> setBlocked(String packageName, {required bool blocked}) async {
    final s = state;
    if (s is! AppsLoaded) return false;
    List<AppRule> withBlocked({required bool b}) => [
      for (final a in s.overview.apps)
        a.packageName == packageName ? a.copyWith(blocked: b) : a,
    ];
    emit(
      AppsLoaded(
        childId: s.childId,
        overview: s.overview.copyWith(apps: withBlocked(b: blocked)),
      ),
    );
    try {
      await _repo.setBlocked(s.childId, packageName, blocked: blocked);
      return true;
    } on Exception {
      emit(s);
      return false;
    }
  }
}
