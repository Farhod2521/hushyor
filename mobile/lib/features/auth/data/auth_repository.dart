// Auth repository — Telegram login oqimi (HUSHYOR.md §9).
import 'package:dio/dio.dart';

import 'package:hushyor/core/network/api_client.dart';

class TelegramLoginStart {
  const TelegramLoginStart({
    required this.loginToken,
    required this.botUrl,
    required this.expiresIn,
  });

  final String loginToken;
  final String botUrl;
  final int expiresIn;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.telegramId,
    required this.language, required this.plan, this.firstName,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        telegramId: json['telegram_id'] as int,
        firstName: json['first_name'] as String?,
        language: json['language'] as String? ?? 'uz',
        plan: json['plan'] as String? ?? 'free',
      );

  final String id;
  final int telegramId;
  final String? firstName;
  final String language;
  final String plan;
}

class AuthRepository {
  AuthRepository(this._client);

  final ApiClient _client;

  /// POST /auth/telegram/start — login token va bot URL oladi.
  Future<TelegramLoginStart> telegramStart(String clientNonce) async {
    try {
      final resp =
          await _client.dio.post<Map<String, dynamic>>(
        '/auth/telegram/start',
        data: {'client_nonce': clientNonce},
      );
      final data = resp.data ?? <String, dynamic>{};
      return TelegramLoginStart(
        loginToken: data['login_token'] as String,
        botUrl: data['bot_url'] as String,
        expiresIn: data['expires_in'] as int,
      );
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }

  /// POST /auth/telegram/status — natija: pending, confirmed (tokenlar bilan).
  Future<AuthPollResult> telegramStatus({
    required String loginToken,
    required String clientNonce,
  }) async {
    try {
      final resp =
          await _client.dio.post<Map<String, dynamic>>(
        '/auth/telegram/status',
        data: {
          'login_token': loginToken,
          'client_nonce': clientNonce,
        },
      );
      final data = resp.data ?? <String, dynamic>{};
      final status = data['status'] as String;
      if (status != 'confirmed') {
        return const AuthPollResult.pending();
      }
      final user =
          AppUser.fromJson(data['user'] as Map<String, dynamic>);
      await _client.saveTokens(
        accessToken: data['access_token'] as String,
        refreshToken: data['refresh_token'] as String,
      );
      await _client.saveFirstName(user.firstName);
      return AuthPollResult.confirmed(user);
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }
}

sealed class AuthPollResult {
  const AuthPollResult();

  const factory AuthPollResult.pending() = AuthPollPending;

  const factory AuthPollResult.confirmed(AppUser user) = AuthPollConfirmed;
}

class AuthPollPending extends AuthPollResult {
  const AuthPollPending();
}

class AuthPollConfirmed extends AuthPollResult {
  const AuthPollConfirmed(this.user);

  final AppUser user;
}
