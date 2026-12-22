// Farzand qurilmasi sifatida ulangan telefonning bosh sahifasi: shu
// telefonda bugun qaysi ilova qancha ishlatilgani (ma'lumot telefonning
// o'zidan, UsageStatsManager orqali).
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:hushyor/core/guard/guard.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/floating_nav_bar.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/home_top_bar.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/features/apps/presentation/apps_tab.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';

/// Bu telefon farzand qurilmasi sifatida ulanganmi. Bosh sahifa shunga
/// qarab farzand ekranini yoki ota-ona ekranini ko'rsatadi.
final ValueNotifier<bool> childPhoneLinked = ValueNotifier(false);

Future<void> refreshChildPhoneLinked() async {
  try {
    final s = await const Guard().status();
    childPhoneLinked.value = s.linked && !s.unlinked;
  } on MissingPluginException {
    childPhoneLinked.value = false;
  } on PlatformException {
    childPhoneLinked.value = false;
  }
}

class MyUsagePage extends StatefulWidget {
  const MyUsagePage({
    required this.name,
    required this.onOpenSettings,
    super.key,
  });

  final String? name;
  final VoidCallback onOpenSettings;

  @override
  State<MyUsagePage> createState() => _MyUsagePageState();
}

class _MyUsagePageState extends State<MyUsagePage> with WidgetsBindingObserver {
  static const _guard = Guard();

  TodaySummary? _today;
  GuardStatus? _status;
  bool _failed = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final status = await _guard.status();
      final today = await _guard.todaySummary();
      if (!mounted) return;
      setState(() {
        _status = status;
        _today = today;
        _failed = false;
      });
    } on PlatformException {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _syncNow() async {
    try {
      await _guard.syncNow();
    } on PlatformException {
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Ota-onaga yuborilmoqda…')));
    await Future<void>.delayed(const Duration(seconds: 3));
    await _load();
  }

  static String _duration(int seconds) {
    if (seconds < 60) return '$seconds s';
    return formatMinutes(seconds ~/ 60);
  }

  static String _ago(DateTime? t) {
    if (t == null) return 'hali yuborilmagan';
    final m = DateTime.now().difference(t).inMinutes;
    if (m < 1) return 'hozir';
    if (m < 60) return '$m daq oldin';
    return '${m ~/ 60} soat oldin';
  }

  @override
  Widget build(BuildContext context) {
    final today = _today;
    final status = _status;
    final first = widget.name?.split(' ').first;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          MediaQuery.viewPaddingOf(context).top + AppSpacing.sm,
          AppSpacing.lg,
          FloatingNavBar.clearance(context),
        ),
        children: [
          HomeTopBar(
            name: widget.name,
            alerts: 0,
            onBell: () {},
            onAvatar: widget.onOpenSettings,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            first == null ? 'Bugun' : 'Salom, $first!',
            style: AppTypography.h1.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (today == null && !_failed)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.huge),
              child: CupertinoActivityIndicator(radius: 14),
            )
          else if (status != null && !status.usageAccess)
            _NeedPermission(
              onGrant: () => unawaited(_guard.openUsageAccessSettings()),
            )
          else ...[
            _TotalCard(
              total: _duration(today?.totalSeconds ?? 0),
              apps: today?.apps.where((a) => a.seconds >= 60).length ?? 0,
            ),
            const SizedBox(height: AppSpacing.md),
            BentoCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  const Icon(
                    CupertinoIcons.checkmark_shield_fill,
                    color: AppColors.green,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Ota-onaga yuborildi: ${_ago(status?.lastSyncAt)}',
                      style: AppTypography.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: _syncNow,
                    child: const Text('Yuborish'),
                  ),
                ],
              ),
            ),
            if (status != null && !status.accessibility) ...[
              const SizedBox(height: AppSpacing.md),
              _NeedAccessibility(
                onOpen: () => unawaited(_guard.openAccessibilitySettings()),
                onAppDetails: () => unawaited(_guard.openAppDetails()),
              ),
            ],
            const SectionLabel('Bugungi ilovalar'),
            if (today == null || today.apps.isEmpty)
              BentoCard(
                child: Text(
                  'Bugun hali ilova ishlatilmagan.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.slate,
                  ),
                ),
              )
            else
              _AppsList(apps: today.apps, format: _duration),
          ],
        ],
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.total, required this.apps});

  final String total;
  final int apps;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: const BoxDecoration(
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
          Text(
            'Bugungi ekran vaqti',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              total,
              style: AppTypography.display.copyWith(color: AppColors.white),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$apps ta ilova ishlatildi',
            style: AppTypography.caption.copyWith(
              color: AppColors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppsList extends StatelessWidget {
  const _AppsList({required this.apps, required this.format});

  final List<TodayApp> apps;
  final String Function(int seconds) format;

  @override
  Widget build(BuildContext context) {
    final max = apps.first.seconds == 0 ? 1 : apps.first.seconds;
    return BentoCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        children: [
          for (final (i, a) in apps.take(30).indexed) ...[
            if (i > 0)
              const Divider(height: 1, indent: 70, color: AppColors.hairline),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  AppIcon(name: a.label, iconBase64: a.iconBase64, size: 40),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                a.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              format(a.seconds),
                              style: AppTypography.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ProgressLine(value: a.seconds / max, height: 6),
                        if (a.launches > 0) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${a.launches} marta ochildi',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.slate,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NeedPermission extends StatelessWidget {
  const _NeedPermission({required this.onGrant});

  final VoidCallback onGrant;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: IconBadge(icon: CupertinoIcons.chart_bar_alt_fill, size: 64),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text(
            'Foydalanish ma’lumotlariga ruxsat bering',
            textAlign: TextAlign.center,
            style: AppTypography.h3,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Ruxsat berilgach, bugun qaysi ilovada qancha vaqt o‘tkazganingiz '
            'shu yerda ko‘rinadi. Xabar va suratlaringiz o‘qilmaydi.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.lg),
          HButton(label: 'Ruxsat berish', onPressed: onGrant),
        ],
      ),
    );
  }
}

/// Bloklash ishlashi uchun "Hushyor himoyasi" (Maxsus imkoniyatlar) kerak.
class _NeedAccessibility extends StatelessWidget {
  const _NeedAccessibility({required this.onOpen, required this.onAppDetails});

  final VoidCallback onOpen;
  final VoidCallback onAppDetails;

  @override
  Widget build(BuildContext context) {
    TextStyle step() =>
        AppTypography.bodySmall.copyWith(color: AppColors.slate);
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              IconBadge(
                icon: CupertinoIcons.shield_lefthalf_fill,
                tone: BadgeTone.orange,
              ),
              SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Text(
                  'Bloklash ishlashi uchun himoyani yoqing',
                  style: AppTypography.h3,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '1. “Yoqish”ni bosing → “Yuklab olingan ilovalar” → '
            '“Hushyor himoyasi” → yoqing.',
            style: step(),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '2. Tugma kulrang bo‘lsa yoki “Cheklangan sozlama” chiqsa: '
            '“Ilova sozlamalari” → yuqoridagi ⋮ → “Cheklangan sozlamalarga '
            'ruxsat berish”, keyin 1-qadamni qaytaring.',
            style: step(),
          ),
          const SizedBox(height: AppSpacing.lg),
          HButton(label: 'Yoqish', onPressed: onOpen),
          const SizedBox(height: AppSpacing.sm),
          HButton(
            label: 'Ilova sozlamalari',
            variant: HButtonVariant.secondary,
            onPressed: onAppDetails,
          ),
        ],
      ),
    );
  }
}
