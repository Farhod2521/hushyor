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

  Future<bool> setBlocked(String packageName, {required bool blocked}) =>
      _change(
        packageName,
        (a) => a.copyWith(blocked: blocked),
        (a, childId) =>
            _repo.setBlocked(childId, packageName, blocked: blocked),
      );

  Future<bool> setLimit(String packageName, {required int? minutes}) => _change(
    packageName,
    (a) => a.withLimit(minutes),
    (a, childId) => _repo.setLimit(
      childId,
      packageName,
      minutes: minutes,
      blocked: a.blocked,
    ),
  );

  /// Ekranda darhol o'zgaradi, xato bo'lsa ortga qaytadi.
  Future<bool> _change(
    String packageName,
    AppRule Function(AppRule) update,
    Future<void> Function(AppRule app, String childId) send,
  ) async {
    final s = state;
    if (s is! AppsLoaded) return false;
    final app = s.overview.apps
        .where((a) => a.packageName == packageName)
        .firstOrNull;
    if (app == null) return false;
    void put(AppRule rule) {
      final now = state;
      if (isClosed || now is! AppsLoaded) return;
      emit(
        AppsLoaded(
          childId: now.childId,
          overview: now.overview.copyWith(
            apps: [
              for (final a in now.overview.apps)
                if (a.packageName == packageName) rule else a,
            ],
          ),
        ),
      );
    }

    put(update(app));
    try {
      await send(app, s.childId);
      return true;
    } on Exception {
      put(app);
      return false;
    }
  }
}
