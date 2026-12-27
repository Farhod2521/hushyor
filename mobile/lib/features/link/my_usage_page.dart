// Farzand qurilmasi sifatida ulangan telefonning bosh sahifasi: shu
// telefonda bugun qaysi ilova qancha ishlatilgani (ma'lumot telefonning
// o'zidan, UsageStatsManager orqali).
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hushyor/core/guard/guard.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/floating_nav_bar.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/h_sheet.dart';
import 'package:hushyor/core/widgets/home_top_bar.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/navy_header.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/features/apps/presentation/apps_tab.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_page.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';
import 'package:hushyor/features/link/more_time_card.dart';

/// Bu telefon farzand qurilmasi sifatida ulanganmi. Bosh sahifa shunga
/// qarab farzand ekranini yoki ota-ona ekranini ko'rsatadi.
final ValueNotifier<bool> childPhoneLinked = ValueNotifier(false);

Future<void> refreshChildPhoneLinked() async {
  try {
    final s = await const Guard().status();
    childPhoneLinked.value = s.linked && !s.unlinked;
    // Doimiy himoya xizmati to'xtatilgan bo'lsa, qayta ishga tushadi.
    if (childPhoneLinked.value) await const Guard().startGuard();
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
    this.onOpenApps,
    super.key,
  });

  final String? name;
  final VoidCallback onOpenSettings;
  final VoidCallback? onOpenApps;

  @override
  State<MyUsagePage> createState() => _MyUsagePageState();
}

class _MyUsagePageState extends State<MyUsagePage> with WidgetsBindingObserver {
  static const _guard = Guard();

  TodaySummary? _today;
  GuardStatus? _status;
  List<GuardTimeRequest> _requests = const [];
  bool _failed = false;
  Timer? _timer;

  /// "Hushyor himoyasini yoqing" oynasi shu ochilishda ko'rsatildimi.
  bool _guardPrompted = false;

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
    if (state == AppLifecycleState.resumed) {
      _guardPrompted = false;
      unawaited(_load());
    }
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
      if (status.linked && !status.accessibility && !_guardPrompted) {
        _guardPrompted = true;
        unawaited(_promptGuard());
      }
      if (status.linked) await _loadRequests();
    } on PlatformException {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Internet bo'lmasa oldingi ro'yxat qoladi.
  Future<void> _loadRequests() async {
    try {
      final requests = await _guard.timeRequests();
      if (mounted) setState(() => _requests = requests);
    } on PlatformException {
      return;
    }
  }

  /// Himoya o'chiq: ilova ochilishi bilan "Yoqish" oynasi.
  Future<void> _promptGuard() async {
    final ok = await showHSheet(
      context,
      icon: CupertinoIcons.shield_lefthalf_fill,
      tone: BadgeTone.orange,
      title: 'Hushyor himoyasini yoqing'.tr,
      text:
          'Ota-onangiz qo‘ygan cheklovlar ishlashi uchun kerak. '
                  '“Yoqish” → “Yuklab olingan ilovalar” → “Hushyor himoyasi” → '
                  'yoqing. Tugma kulrang bo‘lsa: “Ilova sozlamalari” → ⋮ → '
                  '“Cheklangan sozlamalarga ruxsat berish”.'
              .tr,
      actionLabel: 'Yoqish'.tr,
      cancelLabel: 'Keyinroq'.tr,
    );
    if (ok) await _guard.openAccessibilitySettings();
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
    ).showSnackBar(SnackBar(content: Text('Ota-onaga yuborilmoqda…'.tr)));
    await Future<void>.delayed(const Duration(seconds: 3));
    await _load();
  }

  static String _ago(DateTime? t) {
    if (t == null) return 'hali yuborilmagan'.tr;
    final m = DateTime.now().difference(t).inMinutes;
    if (m < 1) return 'hozir'.tr;
    if (m < 60) return trf('{0} daq oldin', [m]);
    return trf('{0} soat oldin', [m ~/ 60]);
  }

  @override
  Widget build(BuildContext context) {
    final today = _today;
    final status = _status;
    final name = status?.childName ?? widget.name ?? 'Mening telefonim'.tr;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.only(bottom: FloatingNavBar.clearance(context)),
        children: [
          NavyHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HomeTopBar(
                  name: widget.name,
                  onDark: true,
                  alerts: 0,
                  onAvatar: widget.onOpenSettings,
                ),
                if (today != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  OwnPhoneHeader(
                    name: name,
                    avatar: status?.childAvatar,
                    today: today,
                    lastSyncAt: status?.lastSyncAt,
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                  if (status != null && !status.accessibility) ...[
                    _NeedAccessibility(
                      onOpen: () =>
                          unawaited(_guard.openAccessibilitySettings()),
                      onAppDetails: () => unawaited(_guard.openAppDetails()),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (status != null && !status.batteryUnrestricted) ...[
                    _NeedBackground(
                      onAllow: () async {
                        await _guard.requestIgnoreBatteryOptimizations();
                      },
                      onAppDetails: () => unawaited(_guard.openAppDetails()),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (status != null &&
                      status.linked &&
                      status.location != LocationAccess.granted) ...[
                    NeedLocation(
                      access: status.location,
                      onAllow: () => unawaited(_guard.requestLocation()),
                      onAppDetails: () => unawaited(_guard.openAppDetails()),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (status?.restriction case final r?) ...[
                    RestrictionCard(restriction: r),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (status != null && status.linked)
                    MoreTimeCard(
                      apps: today?.apps ?? const [],
                      requests: _requests,
                      scheduleActive: status.restriction?.isLock == false,
                      onSent: _loadRequests,
                    ),
                  OwnPhoneOverview(
                    today:
                        today ?? const TodaySummary(totalSeconds: 0, apps: []),
                    onOpenApps: widget.onOpenApps,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  BentoCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.checkmark_shield_fill,
                          color: AppColors.green,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            trf('Ota-onaga yuborildi: {0}', [
                              _ago(status?.lastSyncAt),
                            ]),
                            style: AppTypography.bodySmall,
                          ),
                        ),
                        TextButton(
                          onPressed: _syncNow,
                          child: Text('Yuborish'.tr),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Farzand telefonidagi "Ilovalar" bo'limi: shu telefondagi barcha ilovalar,
/// bugungi vaqti va ota-ona qo'ygan holati (faqat ko'rish uchun).
class MyAppsTab extends StatefulWidget {
  const MyAppsTab({super.key});

  @override
  State<MyAppsTab> createState() => _MyAppsTabState();
}

enum _Filter { all, allowed, blocked }

class _MyAppsTabState extends State<MyAppsTab> with WidgetsBindingObserver {
  static const _guard = Guard();

  TodaySummary? _today;
  bool _failed = false;
  _Filter _filter = _Filter.all;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final today = await _guard.todaySummary(all: true);
      if (mounted) {
        setState(() {
          _today = today;
          _failed = false;
        });
      }
    } on PlatformException {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = _today;
    final apps = [
      for (final a in today?.apps ?? const <TodayApp>[]) appRuleFromToday(a),
    ];
    final blocked = apps.where((a) => a.blocked).length;
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final a in apps)
        if ((_filter == _Filter.all ||
                (_filter == _Filter.blocked) == a.blocked) &&
            (q.isEmpty || a.name.toLowerCase().contains(q)))
          a,
    ];
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          MediaQuery.viewPaddingOf(context).top + AppSpacing.lg,
          AppSpacing.lg,
          FloatingNavBar.clearance(context),
        ),
        children: [
          Text(
            'Ilovalar'.tr,
            style: AppTypography.h1.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Telefoningizdagi barcha ilovalar va ota-onangiz qo‘ygan holat'.tr,
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (today == null && !_failed)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.huge),
              child: CupertinoActivityIndicator(radius: 14),
            )
          else if (today != null && !today.usageAccess)
            _NeedPermission(
              onGrant: () => unawaited(_guard.openUsageAccessSettings()),
            )
          else ...[
            Row(
              children: [
                for (final (i, (f, label)) in [
                  (_Filter.all, trf('Barchasi ({0})', [apps.length])),
                  (
                    _Filter.allowed,
                    trf('Ruxsat ({0})', [apps.length - blocked]),
                  ),
                  (_Filter.blocked, trf('Bloklangan ({0})', [blocked])),
                ].indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: i == 2 ? 13 : 10,
                    child: _FilterChip(
                      label: label,
                      selected: _filter == f,
                      onTap: () => setState(() => _filter = f),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            CupertinoSearchTextField(
              placeholder: 'Ilova qidirish'.tr,
              backgroundColor: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 12,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: AppSpacing.md),
            AppsListCard(
              title: 'Barcha ilovalar'.tr,
              apps: shown,
              mode: AppRowMode.view,
              collapsedCount: null,
              emptyText: apps.isEmpty
                  ? 'Ilovalar topilmadi'.tr
                  : 'Hech narsa topilmadi'.tr,
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.brandBlue : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.brandBlue : AppColors.hairline,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: AppTypography.caption.copyWith(
              fontSize: 13,
              color: selected ? AppColors.onBrand : AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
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
          Text(
            'Foydalanish ma’lumotlariga ruxsat bering'.tr,
            textAlign: TextAlign.center,
            style: AppTypography.h3,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Ruxsat berilgach, bugun qaysi ilovada qancha vaqt o‘tkazganingiz '
                    'shu yerda ko‘rinadi. Xabar va suratlaringiz o‘qilmaydi.'
                .tr,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.lg),
          HButton(label: 'Ruxsat berish'.tr, onPressed: onGrant),
        ],
      ),
    );
  }
}

/// Joylashuv ruxsati. Tizim oynasidan oldin nima yig'ilishi va kimga
/// yuborilishi ochiq aytiladi (Google Play talabi, HUSHYOR.md §14.3).
class NeedLocation extends StatelessWidget {
  const NeedLocation({
    required this.access,
    required this.onAllow,
    required this.onAppDetails,
    super.key,
  });

  final LocationAccess access;
  final VoidCallback onAllow;
  final VoidCallback onAppDetails;

  @override
  Widget build(BuildContext context) {
    final (hint, action) = switch (access) {
      LocationAccess.denied => (
        'Keyingi oynada “Aniq” va “Ilovadan foydalanganda”ni tanlang.'.tr,
        'Joylashuvni yoqish'.tr,
      ),
      LocationAccess.foreground => (
        'Yana bir qadam: ochiladigan sahifada “Har doim ruxsat berish”ni '
                'tanlang.'
            .tr,
        'Har doim ruxsat berish'.tr,
      ),
      _ => (
        'Telefoningizda joylashuv o‘chiq. Uni sozlamalarda yoqing.'.tr,
        'Sozlamani ochish'.tr,
      ),
    };
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconBadge(
                icon: CupertinoIcons.location_solid,
                tone: BadgeTone.green,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Text(
                  'Joylashuvni ota-onangizga ulashish'.tr,
                  style: AppTypography.h3,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Hushyor joylashuvingizni ilova yopiq bo‘lganda ham yig‘adi va '
                    'faqat ulangan ota-onangizga ko‘rsatadi: hozir '
                    'qayerdaligingiz va borgan joylaringiz. Ma’lumot 30 kun '
                    'saqlanadi.'
                .tr,
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            hint,
            style: AppTypography.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          HButton(label: action, onPressed: onAllow),
          if (access != LocationAccess.off) ...[
            const SizedBox(height: AppSpacing.sm),
            HButton(
              label: 'Ilova sozlamalari'.tr,
              variant: HButtonVariant.secondary,
              onPressed: onAppDetails,
            ),
          ],
        ],
      ),
    );
  }
}

/// Ilova yopilganda ham ota-onaga yuborilishi uchun batareya cheklovi
/// olib tashlanishi kerak (ayniqsa Xiaomi, Samsung telefonlarida).
class _NeedBackground extends StatelessWidget {
  const _NeedBackground({required this.onAllow, required this.onAppDetails});

  final VoidCallback onAllow;
  final VoidCallback onAppDetails;

  @override
  Widget build(BuildContext context) {
    TextStyle step() =>
        AppTypography.bodySmall.copyWith(color: AppColors.slate);
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconBadge(
                icon: CupertinoIcons.battery_25_percent,
                tone: BadgeTone.orange,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Text(
                  'Ilova yopilganda ham ishlashi uchun'.tr,
                  style: AppTypography.h3,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '1. “Ruxsat berish”ni bosing va batareya cheklovini olib '
                    'tashlang.'
                .tr,
            style: step(),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '2. Xiaomi’da: “Ilova sozlamalari” → “Avtomatik ishga tushish”ni '
                    'yoqing, “Batareya tejash” → “Cheklovsiz”ni tanlang.'
                .tr,
            style: step(),
          ),
          const SizedBox(height: AppSpacing.lg),
          HButton(label: 'Ruxsat berish'.tr, onPressed: onAllow),
          const SizedBox(height: AppSpacing.sm),
          HButton(
            label: 'Ilova sozlamalari'.tr,
            variant: HButtonVariant.secondary,
            onPressed: onAppDetails,
          ),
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
          Row(
            children: [
              const IconBadge(
                icon: CupertinoIcons.shield_lefthalf_fill,
                tone: BadgeTone.orange,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Text(
                  'Bloklash ishlashi uchun himoyani yoqing'.tr,
                  style: AppTypography.h3,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '1. “Yoqish”ni bosing → “Yuklab olingan ilovalar” → '
                    '“Hushyor himoyasi” → yoqing.'
                .tr,
            style: step(),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '2. Tugma kulrang bo‘lsa yoki “Cheklangan sozlama” chiqsa: '
                    '“Ilova sozlamalari” → yuqoridagi ⋮ → “Cheklangan '
                    'sozlamalarga ruxsat berish”, keyin 1-qadamni qaytaring.'
                .tr,
            style: step(),
          ),
          const SizedBox(height: AppSpacing.lg),
          HButton(label: 'Yoqish'.tr, onPressed: onOpen),
          const SizedBox(height: AppSpacing.sm),
          HButton(
            label: 'Ilova sozlamalari'.tr,
            variant: HButtonVariant.secondary,
            onPressed: onAppDetails,
          ),
        ],
      ),
    );
  }
}

/// Ota-ona telefonining "Ilovalar" bo'limi: telefon egasining o'z ilovalari
/// va bugun ularda o'tkazgan vaqti. Holat (ruxsat/blok) va filtrlar yo'q.
class OwnAppsTab extends StatefulWidget {
  const OwnAppsTab({this.refreshKey = 0, super.key});

  /// O'zgarsa ro'yxat qayta yuklanadi (bo'limga qayta kirilganda).
  final int refreshKey;

  @override
  State<OwnAppsTab> createState() => _OwnAppsTabState();
}

class _OwnAppsTabState extends State<OwnAppsTab> with WidgetsBindingObserver {
  static const _guard = Guard();

  TodaySummary? _today;
  bool _failed = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  @override
  void didUpdateWidget(OwnAppsTab old) {
    super.didUpdateWidget(old);
    if (old.refreshKey != widget.refreshKey) unawaited(_load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final today = await _guard.todaySummary(all: true);
      if (mounted) {
        setState(() {
          _today = today;
          _failed = false;
        });
      }
    } on PlatformException {
      if (mounted) setState(() => _failed = true);
    } on MissingPluginException {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = _today;
    final apps = [...?today?.apps]
      ..sort((a, b) => b.seconds.compareTo(a.seconds));
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final a in apps)
        if (q.isEmpty || a.label.toLowerCase().contains(q)) a,
    ];
    final used = apps.where((a) => a.seconds >= 60).length;
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.brandBlue,
      backgroundColor: AppColors.white,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          MediaQuery.viewPaddingOf(context).top + AppSpacing.lg,
          AppSpacing.lg,
          FloatingNavBar.clearance(context),
        ),
        children: [
          Text(
            'Ilovalar'.tr,
            style: AppTypography.h1.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Telefoningizdagi ilovalar va bugun ularda o‘tkazgan vaqtingiz'.tr,
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (today == null && !_failed)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.huge),
              child: CupertinoActivityIndicator(radius: 14),
            )
          else if (today == null)
            Text(
              'Ilovalar ro‘yxati yuklanmadi'.tr,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
            )
          else if (!today.usageAccess)
            _NeedPermission(
              onGrant: () => unawaited(_guard.openUsageAccessSettings()),
            )
          else ...[
            _OwnTodayCard(today: today, usedApps: used),
            const SizedBox(height: AppSpacing.md),
            CupertinoSearchTextField(
              placeholder: 'Ilova qidirish'.tr,
              backgroundColor: AppColors.white,
              style: AppTypography.bodySmall,
              borderRadius: BorderRadius.circular(16),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 12,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: AppSpacing.md),
            BentoCard(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    trf('Barcha ilovalar · {0}', [apps.length]),
                    style: AppTypography.h3.copyWith(fontSize: 17),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (shown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.lg,
                      ),
                      child: Text(
                        apps.isEmpty
                            ? 'Ilovalar topilmadi'.tr
                            : 'Hech narsa topilmadi'.tr,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    )
                  else
                    for (final (i, a) in shown.indexed) ...[
                      if (i > 0) Divider(height: 1, color: AppColors.hairline),
                      _OwnAppRow(
                        app: a,
                        total: today.totalSeconds,
                        max: apps.first.seconds,
                      ),
                    ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bugungi umumiy vaqt, kechagiga nisbatan o'zgarish va qisqa ko'rsatkichlar.
class _OwnTodayCard extends StatelessWidget {
  const _OwnTodayCard({required this.today, required this.usedApps});

  final TodaySummary today;
  final int usedApps;

  @override
  Widget build(BuildContext context) {
    final change = today.changePercent;
    final less = (change ?? 0) <= 0;
    final fg = less ? AppColors.mintText : AppColors.chartVideo;
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bugungi ekran vaqti'.tr,
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (change != null)
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: less ? AppColors.greenSoft : AppColors.warnSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      trf('{0}{1}% kechagidan', [
                        if (less) '−' else '+',
                        change.abs(),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontSize: 13,
                        color: fg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            formatMinutes(today.totalSeconds ~/ 60),
            style: AppTypography.display.copyWith(fontSize: 40, height: 1.1),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              for (final (i, (icon, value, label)) in [
                (
                  CupertinoIcons.square_grid_2x2_fill,
                  '$usedApps',
                  'Ishlatilgan ilovalar'.tr,
                ),
                (
                  CupertinoIcons.arrow_up_right_square_fill,
                  '${today.launches}',
                  'Ochilgan'.tr,
                ),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.sm + 2),
                    decoration: BoxDecoration(
                      color: AppColors.mist,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(icon, size: 18, color: AppColors.brandBlue),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                value,
                                style: AppTypography.h3.copyWith(fontSize: 17),
                              ),
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption.copyWith(
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _OwnAppRow extends StatelessWidget {
  const _OwnAppRow({required this.app, required this.total, required this.max});

  final TodayApp app;
  final int total;
  final int max;

  @override
  Widget build(BuildContext context) {
    final minutes = app.seconds ~/ 60;
    final share = total == 0 ? 0 : (app.seconds * 100 / total).round();
    final usedText = minutes == 0
        ? 'Bugun ochilmagan'.tr
        : app.launches > 0
        ? '${formatMinutesLong(minutes)} · '
              '${trf('{0} marta', [app.launches])}'
        : formatMinutesLong(minutes);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          AppIcon(name: app.label, iconBase64: app.iconBase64),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  app.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  usedText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(fontSize: 12),
                ),
                if (minutes > 0) ...[
                  const SizedBox(height: 6),
                  ProgressLine(
                    value: max == 0 ? 0 : app.seconds / max,
                    height: 5,
                  ),
                ],
              ],
            ),
          ),
          if (minutes > 0) ...[
            const SizedBox(width: AppSpacing.md),
            Text(
              '$share%',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.brandBlue,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
