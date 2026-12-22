// Telegram login cubit — §9 oqimi (start → bot → poll → confirmed).
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/features/auth/data/auth_repository.dart';
import 'package:url_launcher/url_launcher.dart';

sealed class LoginState {
  const LoginState();
}

class LoginIdle extends LoginState {
  const LoginIdle();
}

/// /auth/telegram/start javobi kutilmoqda.
class LoginStarting extends LoginState {
  const LoginStarting();
}

class LoginWaiting extends LoginState {
  const LoginWaiting({required this.botUrl});

  final String botUrl;
}

class LoginExpired extends LoginState {
  const LoginExpired();
}

class LoginSuccess extends LoginState {
  const LoginSuccess({required this.user});

  final AppUser user;
}

class LoginFailure extends LoginState {
  const LoginFailure({required this.code, this.detail});

  final String code;

  /// Texnik sabab (tarmoq xatosi turi), muammoni aniqlash uchun.
  final String? detail;
}

class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._repo) : super(const LoginIdle());

  final AuthRepository _repo;

  static const _pollInterval = Duration(seconds: 2);
  static const _maxWait = Duration(minutes: 5);

  Future<void> startLogin() async {
    // client_nonce — faqat ilovada saqlanadi (§9): har urinishda yangi.
    final nonce = _generateNonce();
    emit(const LoginStarting());
    try {
      final start = await _repo.telegramStart(nonce);
      if (isClosed) return;
      emit(LoginWaiting(botUrl: start.botUrl));
      await openBot(start.botUrl);
      await _poll(start.loginToken, nonce);
    } on ApiError catch (e) {
      if (!isClosed) emit(LoginFailure(code: e.code, detail: e.message));
    }
  }

  Future<void> openBot(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  Future<void> _poll(String loginToken, String nonce) async {
    final deadline = DateTime.now().add(_maxWait);
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(_pollInterval);
      if (isClosed) {
        return;
      }
      try {
        final result = await _repo.telegramStatus(
          loginToken: loginToken,
          clientNonce: nonce,
        );
        if (isClosed) return;
        if (result is AuthPollConfirmed) {
          emit(LoginSuccess(user: result.user));
          return;
        }
      } on ApiError catch (e) {
        if (isClosed) return;
        if (e.code == 'LOGIN_TOKEN_INVALID') {
          emit(const LoginExpired());
          return;
        }
        // Tarmoq xatosi — poll davom etadi.
      }
    }
    if (!isClosed) {
      emit(const LoginExpired());
    }
  }

  String _generateNonce() {
    final rnd = Random.secure();
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(
      32,
      (_) => chars[rnd.nextInt(chars.length)],
    ).join();
  }
}
