// Dio client va token saqlash (parent) — HUSHYOR.md §12.3 core/network.
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:hushyor/app/app_config.dart';

/// API xatolari — backend §6.3 formatida: {"error": {"code", "message"}}.
class ApiError implements Exception {
  ApiError({required this.code, this.message});

  final String code;
  final String? message;

  @override
  String toString() => 'ApiError($code)';
}

class ApiClient {
  ApiClient({required AppConfig config})
    : _secure = const FlutterSecureStorage() {
    final options = BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
    );
    // Refresh so'rovi interceptor'siz alohida Dio orqali yuboriladi.
    _plainDio = Dio(options);
    _dio = Dio(options)..interceptors.add(_AuthInterceptor(this));
  }

  late final Dio _dio;
  late final Dio _plainDio;
  final FlutterSecureStorage _secure;

  /// Refresh ham rad etilganda chaqiriladi (login ekraniga o'tish, §12.4).
  VoidCallback? onSessionExpired;

  Future<bool>? _refreshing;

  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';
  static const _firstNameKey = 'user_first_name';

  Dio get dio => _dio;

  Future<String?> get accessToken => _secure.read(key: _accessKey);
  Future<String?> get refreshToken => _secure.read(key: _refreshKey);

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _secure.write(key: _accessKey, value: accessToken);
    await _secure.write(key: _refreshKey, value: refreshToken);
  }

  Future<void> clearTokens() async {
    await _secure.delete(key: _accessKey);
    await _secure.delete(key: _refreshKey);
    await _secure.delete(key: _firstNameKey);
  }

  /// Kirgan foydalanuvchi bormi (to'g'ridan-to'g'ri bosh sahifaga).
  Future<bool> get hasSession async => (await refreshToken) != null;

  /// Bosh sahifadagi salomlashuv uchun ism (GET /me hali yo'q).
  Future<String?> get firstName => _secure.read(key: _firstNameKey);

  Future<void> saveFirstName(String? name) async {
    if (name == null || name.isEmpty) return;
    await _secure.write(key: _firstNameKey, value: name);
  }

  /// POST /auth/refresh — yangi token juftligini oladi (rotatsiya).
  /// Bir vaqtda kelgan bir nechta 401 uchun bitta so'rov yuboriladi.
  Future<bool> refreshSession() =>
      _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<bool> _doRefresh() async {
    final refresh = await refreshToken;
    if (refresh == null) return false;
    try {
      final resp = await _plainDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refresh_token': refresh},
      );
      final data = resp.data!;
      await saveTokens(
        accessToken: data['access_token'] as String,
        refreshToken: data['refresh_token'] as String,
      );
      return true;
    } on DioException catch (e) {
      // Faqat server sessiyani rad etsa chiqaramiz; tarmoq xatosida
      // tokenlar saqlanib qoladi (internet qaytganda davom etadi).
      if (e.response?.statusCode == 401) {
        await clearTokens();
        onSessionExpired?.call();
      }
      return false;
    }
  }

  /// POST /auth/logout + mahalliy tokenlarni o'chirish.
  Future<void> logout() async {
    final refresh = await refreshToken;
    if (refresh != null) {
      try {
        await _plainDio.post<void>(
          '/auth/logout',
          data: {'refresh_token': refresh},
        );
      } on DioException {
        // Server bilan aloqa bo'lmasa ham mahalliy chiqish bajariladi.
      }
    }
    await clearTokens();
  }

  /// So'rovni bajaradi, tarmoq va server xatosini [ApiError] ga aylantiradi.
  Future<T> guarded<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw fromDio(e);
    }
  }

  /// Backend xatosini §6.3 formatidan o'qib ApiError qaytaradi.
  static ApiError fromDio(DioException e) {
    final data = e.response?.data;
    // Backend xatolari: {"error": {...}} yoki FastAPI'ning {"detail": {...}}.
    final err = data is Map
        ? (data['error'] is Map ? data['error'] : data['detail'])
        : null;
    if (err is Map) {
      return ApiError(
        code: (err['code'] ?? 'UNKNOWN').toString(),
        message: err['message']?.toString(),
      );
    }
    final status = e.response?.statusCode;
    if (status != null) {
      return ApiError(code: 'HTTP_$status', message: 'Server javobi: $status');
    }
    // Javob umuman kelmadi: sababini ko'rsatish uchun saqlab qo'yamiz.
    return ApiError(
      code: 'NETWORK_ERROR',
      message: '${e.type.name}: ${e.error ?? e.message ?? ''}',
    );
  }
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._client);

  final ApiClient _client;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _client.accessToken;
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // 401 → refresh → so'rovni qayta yuborish (§12.4).
    final req = err.requestOptions;
    final isAuthCall = req.path.startsWith('/auth/');
    if (err.response?.statusCode != 401 ||
        isAuthCall ||
        req.extra['retried'] == true) {
      handler.next(err);
      return;
    }
    if (!await _client.refreshSession()) {
      handler.next(err);
      return;
    }
    try {
      req.extra['retried'] = true;
      req.headers['Authorization'] = 'Bearer ${await _client.accessToken}';
      handler.resolve(await _client.dio.fetch<dynamic>(req));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
