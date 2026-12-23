// Sozlamalardagi "Ulanish kodingiz": har bir telefonda turadi. Ota-ona shu
// kodni kiritsa, telefon farzand qurilmasi bo'lib ulanadi va ekran vaqti
// ota-onaga yuboriladi.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hushyor/core/guard/guard.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/h_sheet.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/features/link/link_api.dart';
import 'package:hushyor/features/link/my_usage_page.dart';

class MyCodeCard extends StatefulWidget {
  const MyCodeCard({super.key});

  @override
  State<MyCodeCard> createState() => _MyCodeCardState();
}

class _MyCodeCardState extends State<MyCodeCard> with WidgetsBindingObserver {
  static const _guard = Guard();
  static const _pollEvery = Duration(seconds: 5);

  late final LinkApi _api = LinkApi(context.read<ApiClient>());
  LinkCode? _code;
  GuardStatus? _guardStatus;
  bool _failed = false;
  Timer? _tick;
  Timer? _poll;

  /// Bu telefon allaqachon farzand qurilmasi sifatida ulangan.
  bool get _linked =>
      (_guardStatus?.linked ?? false) && !(_guardStatus?.unlinked ?? false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    _poll?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Ruxsat sozlamalaridan qaytganda holat yangilanadi.
    if (state == AppLifecycleState.resumed) unawaited(_start());
  }

  Future<GuardStatus?> _readGuard() async {
    try {
      return await _guard.status();
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> _start() async {
    final status = await _readGuard();
    if (!mounted) return;
    setState(() => _guardStatus = status);
    childPhoneLinked.value = _linked;
    if (_linked) {
      _stopTimers();
      // Ruxsat yangi berilgan bo'lishi mumkin: ota-ona darhol ko'rsin.
      try {
        await _guard.syncNow();
      } on PlatformException {
        // Keyingi rejali sinxronlashda yuboriladi.
      }
      return;
    }
    await _loadCode();
  }

  void _stopTimers() {
    _tick?.cancel();
    _poll?.cancel();
  }

  Future<void> _loadCode() async {
    try {
      Map<String, Object?> info;
      try {
        info = await _guard.deviceInfo();
      } on MissingPluginException {
        info = const {};
      }
      final code = await _api.myCode(info);
      if (!mounted) return;
      setState(() {
        _code = code;
        _failed = false;
      });
      _stopTimers();
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (DateTime.now().isAfter(code.expiresAt)) {
          _stopTimers();
          unawaited(_loadCode());
        } else {
          setState(() {});
        }
      });
      _poll = Timer.periodic(_pollEvery, (_) => _checkLinked());
    } on ApiError {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _checkLinked() async {
    try {
      final s = await _api.status();
      final token = s.deviceToken;
      if (!s.linked || token == null || !mounted) return;
      _stopTimers();
      await _guard.setCredentials(
        apiBaseUrl: _api.apiBaseUrl,
        deviceToken: token,
      );
      await _guard.startGuard();
      await _api.ack();
      await HapticFeedback.mediumImpact();
      final status = await _readGuard();
      if (!mounted) return;
      setState(() => _guardStatus = status);
      childPhoneLinked.value = _linked;
      final who = s.parentName == null ? 'Ota-onangiz'.tr : s.parentName!;
      final ok = await showHSheet(
        context,
        icon: CupertinoIcons.checkmark_shield_fill,
        tone: BadgeTone.green,
        title: 'Telefon ulandi'.tr,
        text: trf(
          '{0} bu telefonni ulandi. Ekran vaqtini hisoblash uchun '
          '“Foydalanish ma’lumotlari”ga ruxsat bering: ro‘yxatdan Hushyor’ni '
          'tanlab, ruxsatni yoqing. Xabar va suratlaringiz o‘qilmaydi.',
          [who],
        ),
        actionLabel: 'Ruxsat berish'.tr,
        cancelLabel: 'Keyinroq'.tr,
      );
      if (ok) await _guard.openUsageAccessSettings();
    } on ApiError {
      // Keyingi so'rovda yana tekshiriladi.
    } on PlatformException {
      // Native qism yo'q (masalan, iOS): faqat kod ko'rinadi.
    }
  }

  Future<void> _copy() async {
    final code = _code;
    if (code == null) return;
    await Clipboard.setData(ClipboardData(text: code.code));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Kod nusxalandi'.tr)));
  }

  @override
  Widget build(BuildContext context) {
    if (_linked) return _linkedCard();
    final code = _code;
    if (code == null) {
      return BentoCard(
        onTap: _failed ? _loadCode : null,
        child: SizedBox(
          height: 96,
          child: Center(
            child: _failed
                ? Text(
                    'Kod olinmadi. Qayta urinish uchun bosing.'.tr,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.slate,
                    ),
                  )
                : const CupertinoActivityIndicator(),
          ),
        ),
      );
    }
    final left = code.expiresAt.difference(DateTime.now());
    final mm = left.inMinutes.clamp(0, 99).toString().padLeft(2, '0');
    final ss = (left.inSeconds % 60).clamp(0, 59).toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brandBlue, AppColors.brandBlueDeep],
        ),
        borderRadius: BentoCard.radius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Ulanish kodingiz'.tr,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.onBrand.withValues(alpha: 0.85),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.onBrand.withValues(alpha: 0.18),
                  borderRadius: AppRadii.pill,
                ),
                child: Text(
                  trf('Yangilanadi: {0}:{1}', [mm, ss]),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.onBrand,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Pressable(
            onTap: _copy,
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${code.code.substring(0, 3)} ${code.code.substring(3)}',
                      style: AppTypography.display.copyWith(
                        color: AppColors.onBrand,
                        fontSize: 46,
                        letterSpacing: 4,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                Icon(
                  CupertinoIcons.doc_on_doc,
                  color: AppColors.onBrand.withValues(alpha: 0.85),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Ota-onangiz shu kodni o‘z ilovasida kiritsa, bu telefon '
                    'unga ulanadi. Kod har soatda o‘zgaradi.'
                .tr,
            style: AppTypography.caption.copyWith(
              color: AppColors.onBrand.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  Widget _linkedCard() {
    final usage = _guardStatus?.usageAccess ?? false;
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconBadge(
                icon: CupertinoIcons.checkmark_shield_fill,
                tone: BadgeTone.green,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bu telefon ulangan'.tr,
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      usage
                          ? 'Ekran vaqti ota-onaga yuborilmoqda'.tr
                          : 'Foydalanish ma’lumotlariga ruxsat kerak'.tr,
                      style: AppTypography.caption.copyWith(
                        color: usage ? AppColors.green : AppColors.crimson,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!usage) ...[
            const SizedBox(height: AppSpacing.lg),
            HButton(
              label: 'Ruxsat berish'.tr,
              onPressed: () => unawaited(_guard.openUsageAccessSettings()),
            ),
          ],
        ],
      ),
    );
  }
}
