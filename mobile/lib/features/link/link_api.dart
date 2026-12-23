// Bitta ilova, kod bilan ulash: har bir telefonda soatlik 6 belgili kod,
// ota-ona farzand telefonidagi kodni kiritadi (backend: api/v1/link.py).
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/network/api_client.dart';

/// Kodda faqat shu belgilar bo'ladi (O/0 va I/1 chalkashmasin).
const linkCodeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const linkCodeLength = 6;

class LinkCode {
  const LinkCode({required this.code, required this.expiresAt});

  final String code;
  final DateTime expiresAt;
}

class LinkStatus {
  const LinkStatus({
    required this.linked,
    this.deviceToken,
    this.childName,
    this.parentName,
  });

  final bool linked;
  final String? deviceToken;
  final String? childName;
  final String? parentName;
}

class LinkApi {
  const LinkApi(this._api);

  final ApiClient _api;

  String get apiBaseUrl => _api.dio.options.baseUrl;

  /// POST /me/link-code — shu telefonning joriy kodi.
  Future<LinkCode> myCode(Map<String, Object?> deviceInfo) => _call(() async {
    final resp = await _api.dio.post<Map<String, dynamic>>(
      '/me/link-code',
      data: {
        'manufacturer': deviceInfo['manufacturer'],
        'model': deviceInfo['model'],
        'os_version': deviceInfo['osVersion'],
        'app_version': deviceInfo['appVersion'],
      },
    );
    final j = resp.data!;
    return LinkCode(
      code: j['code'] as String,
      expiresAt: DateTime.parse(j['expires_at'] as String).toLocal(),
    );
  });

  /// GET /me/link-status — ota-ona shu telefonni uladimi.
  Future<LinkStatus> status() => _call(() async {
    final resp = await _api.dio.get<Map<String, dynamic>>('/me/link-status');
    final j = resp.data!;
    return LinkStatus(
      linked: j['linked'] == true,
      deviceToken: j['device_token'] as String?,
      childName: j['child_name'] as String?,
      parentName: j['parent_name'] as String?,
    );
  });

  /// Token telefonga saqlandi: serverdagi vaqtinchalik nusxa o'chadi.
  Future<void> ack() => _call(() async {
    await _api.dio.post<void>('/me/link-status/ack');
  });

  /// POST /children/link — ota-ona kodni kiritadi. Farzand id'si va ismi
  /// qaytadi (ism berilmasa, telefon egasining ismi olinadi).
  /// [childId] berilsa, telefon mavjud farzandga ulanadi.
  Future<({String id, String name})> link({
    required String code,
    String? childId,
    String? name,
    int? birthYear,
    String? avatar,
  }) => _call(() async {
    final resp = await _api.dio.post<Map<String, dynamic>>(
      '/children/link',
      data: {
        'code': code,
        'child_id': ?childId,
        'name': ?name,
        'birth_year': ?birthYear,
        'avatar': ?avatar,
      },
    );
    return (
      id: resp.data!['id'] as String,
      name: resp.data!['name'] as String? ?? '',
    );
  });

  Future<T> _call<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on DioException catch (e) {
      throw ApiClient.fromDio(e);
    }
  }
}

/// Kod kiritish maydoni uchun: faqat ruxsat etilgan belgilar, katta harf.
class LinkCodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text
        .toUpperCase()
        .split('')
        .where(linkCodeAlphabet.contains)
        .take(linkCodeLength)
        .join();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Server xatosini ota-onaga tushunarli matnga aylantiradi.
String linkErrorText(ApiError e) => switch (e.code) {
  'CODE_INVALID' => 'Kod noto‘g‘ri yoki muddati o‘tgan'.tr,
  'OWN_CODE' => 'Bu sizning kodingiz. Farzand telefonidagi kodni kiriting'.tr,
  'RATE_LIMITED' => 'Ko‘p urinish. 10 daqiqadan keyin qayta urining'.tr,
  'CHILDREN_LIMIT_REACHED' =>
    e.message ?? 'Farzandlar soni chegarasiga yetdi'.tr,
  _ => 'Ulab bo‘lmadi. Internetni tekshiring.'.tr,
};
