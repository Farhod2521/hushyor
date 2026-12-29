// Parent asosiy qobig'i: pastki menyu bilan 4 tab (HUSHYOR.md §13.7).
// Bosh sahifa · Ilovalar · Statistika · Sozlamalar
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:hushyor/app/app_config.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/core/settings/app_settings.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/theme.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/floating_nav_bar.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/h_sheet.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/features/apps/presentation/apps_page.dart';
import 'package:hushyor/features/children/presentation/add_child_flow.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_page.dart';
import 'package:hushyor/features/link/my_code_card.dart';
import 'package:hushyor/features/link/my_usage_page.dart';
import 'package:hushyor/features/stats/stats_tab.dart';
import 'package:hushyor/features/stats/usage_report.dart';

class ParentShell extends StatefulWidget {
  const ParentShell({super.key});

  @override
  State<ParentShell> createState() => _ParentShellState();
}

class _ParentShellState extends State<ParentShell> with WidgetsBindingObserver {
  int _index = 0;
  int _appsRefresh = 0;
  int _statsRefresh = 0;
  String? _parentName;
  late final DashboardCubit _dashboard = DashboardCubit(
    context.read<DashboardRepository>(),
  )..load();

  /// Ota-ona ekrani ochiq turganda farzand ma'lumoti har daqiqada yangilanadi.
  Timer? _live;
  bool _resumed = true;

  /// Kontent status bar ostiga kirganmi (har tab uchun alohida).
  final Set<int> _scrolledTabs = {};

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    // Farzand telefonining bosh sahifasida tepada to'q panel turadi: u
    // o'tib ketgachgina.
    final navy = _index == 0 && childPhoneLinked.value;
    final scrolled = n.metrics.pixels > (navy ? 200 : 6);
    if (scrolled != _scrolledTabs.contains(_index)) {
      setState(
        () =>
            scrolled ? _scrolledTabs.add(_index) : _scrolledTabs.remove(_index),
      );
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    childPhoneLinked.addListener(_onRoleChanged);
    unawaited(refreshChildPhoneLinked());
    _live = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!_resumed || childPhoneLinked.value) return;
      unawaited(_dashboard.load());
      if (_index == 1) setState(() => _appsRefresh++);
    });
    context.read<ApiClient>().firstName.then((name) {
      if (mounted) setState(() => _parentName = name);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    childPhoneLinked.removeListener(_onRoleChanged);
    _live?.cancel();
    unawaited(_dashboard.close());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Ilovaga qaytganda farzand telefonidan kelgan yangi ma'lumot ko'rinsin.
    _resumed = state == AppLifecycleState.resumed;
    if (_resumed) _refresh();
  }

  /// Telefon farzand qurilmasi sifatida ulansa (yoki uzilsa), bosh sahifa
  /// darhol yangi rolda ochiladi.
  void _onRoleChanged() {
    if (!mounted) return;
    setState(() => _index = 0);
  }

  void _refresh() {
    unawaited(_dashboard.load());
    setState(() => _appsRefresh++);
  }

  void _go(int i) {
    if (i == _index) return;
    setState(() => _index = i);
    if (i == 0 || i == 1) _refresh();
    if (i == 2) setState(() => _statsRefresh++);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _dashboard,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.overlay,
        // Android "orqaga": avval bosh sahifaga qaytadi.
        child: PopScope(
          canPop: _index == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _go(0);
          },
          child: Scaffold(
            extendBody: true,
            body: SoftBackground(
              rich: _index == 0 && !childPhoneLinked.value,
              child: Stack(
                children: [
                  NotificationListener<ScrollNotification>(
                    onNotification: _onScroll,
                    child: IndexedStack(
                      index: _index,
                      children: [
                        // Farzand qurilmasi sifatida ulangan telefonda
                        // bosh sahifa va ilovalar shu telefonning o'zi.
                        ValueListenableBuilder<bool>(
                          valueListenable: childPhoneLinked,
                          builder: (context, linked, _) => linked
                              ? MyUsagePage(
                                  name: _parentName,
                                  onOpenSettings: () => _go(3),
                                  onOpenApps: () => _go(1),
                                )
                              : DashboardPage(
                                  parentName: _parentName,
                                  onOpenSettings: () => _go(3),
                                ),
                        ),
                        ValueListenableBuilder<bool>(
                          valueListenable: childPhoneLinked,
                          builder: (context, linked, _) => linked
                              ? const MyAppsTab()
                              : OwnAppsTab(refreshKey: _appsRefresh),
                        ),
                        ValueListenableBuilder<bool>(
                          valueListenable: childPhoneLinked,
                          builder: (context, linked, _) =>
                              BlocBuilder<DashboardCubit, DashboardState>(
                                builder: (context, state) => StatsTab(
                                  ownPhone: linked,
                                  refreshKey: _statsRefresh,
                                  children: state is DashboardLoaded
                                      ? state.children
                                      : const [],
                                  loaderFor: (id) => linked
                                      ? ownUsage
                                      : apiUsage(context.read<ApiClient>(), id),
                                ),
                              ),
                        ),
                        _SettingsTab(name: _parentName),
                      ],
                    ),
                  ),
                  AnimatedOpacity(
                    opacity: _scrolledTabs.contains(_index) ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const _StatusBarScrim(),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: FloatingNavBar(
              currentIndex: _index,
              onTap: _go,
              items: [
                FloatingNavItem(
                  icon: CupertinoIcons.house,
                  activeIcon: CupertinoIcons.house_fill,
                  label: 'Bosh sahifa'.tr,
                ),
                FloatingNavItem(
                  icon: CupertinoIcons.square_grid_2x2,
                  activeIcon: CupertinoIcons.square_grid_2x2_fill,
                  label: 'Ilovalar'.tr,
                ),
                FloatingNavItem(
                  icon: CupertinoIcons.chart_bar,
                  activeIcon: CupertinoIcons.chart_bar_fill,
                  label: 'Statistika'.tr,
                ),
                FloatingNavItem(
                  icon: CupertinoIcons.gear,
                  activeIcon: CupertinoIcons.gear_solid,
                  label: 'Sozlamalar'.tr,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Aylantirilganda kontent soat va batareya ostida chalkashmasligi uchun.
class _StatusBarScrim extends StatelessWidget {
  const _StatusBarScrim();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        height: MediaQuery.viewPaddingOf(context).top + AppSpacing.sm,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.72, 1],
            colors: [AppColors.mist, AppColors.mist.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class _TabTitle extends StatelessWidget {
  const _TabTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        MediaQuery.viewPaddingOf(context).top + AppSpacing.lg,
        AppSpacing.xl,
        0,
      ),
      child: Text(
        text,
        style: AppTypography.h1.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _SettingsTab extends StatelessWidget {
  const _SettingsTab({required this.name});

  final String? name;

  Future<void> _logout(BuildContext context) async {
    final router = GoRouter.of(context);
    final api = context.read<ApiClient>();
    final ok = await showHSheet(
      context,
      icon: CupertinoIcons.square_arrow_right,
      tone: BadgeTone.crimson,
      title: 'Hisobdan chiqasizmi?'.tr,
      text: 'Qayta kirish uchun Telegram orqali tasdiqlash kerak bo‘ladi.'.tr,
      actionLabel: 'Chiqish'.tr,
      actionVariant: HButtonVariant.danger,
      cancelLabel: 'Bekor qilish'.tr,
    );
    if (!ok) return;
    await api.logout();
    router.go('/onboarding');
  }

  Future<void> _pickLang(BuildContext context) async {
    final settings = AppSettings.instance;
    final lang = await showOptionsSheet<AppLang>(
      context,
      title: 'Ilova tili'.tr,
      options: [
        for (final l in AppLang.values)
          SheetOption(
            value: l,
            label: '${l.title}  ·  ${l.subtitle}',
            selected: l == settings.lang,
          ),
      ],
    );
    if (lang != null) await settings.setLang(lang);
  }

  static String _themeLabel(ThemeMode m) => switch (m) {
    ThemeMode.system => 'Tizim bo‘yicha'.tr,
    ThemeMode.light => 'Yorug‘'.tr,
    ThemeMode.dark => 'Qorong‘i'.tr,
  };

  Future<void> _pickTheme(BuildContext context) async {
    final settings = AppSettings.instance;
    final mode = await showOptionsSheet<ThemeMode>(
      context,
      title: 'Mavzu'.tr,
      options: [
        for (final (m, icon) in [
          (ThemeMode.system, CupertinoIcons.device_phone_portrait),
          (ThemeMode.light, CupertinoIcons.sun_max_fill),
          (ThemeMode.dark, CupertinoIcons.moon_fill),
        ])
          SheetOption(
            value: m,
            label: _themeLabel(m),
            leading: Icon(icon, color: AppColors.brandBlue, size: 22),
            selected: m == settings.themeMode,
          ),
      ],
    );
    if (mode != null) await settings.setThemeMode(mode);
  }

  @override
  Widget build(BuildContext context) {
    HRow soon(
      IconData icon,
      BadgeTone tone,
      String label,
      String text, {
      String? value,
    }) => HRow(
      icon: icon,
      tone: tone,
      label: label,
      value: value,
      onTap: () => showSoonSheet(
        context,
        icon: icon,
        tone: tone,
        title: label,
        text: text,
      ),
    );

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(bottom: FloatingNavBar.clearance(context)),
      children: [
        _TabTitle('Sozlamalar'.tr),
        const SizedBox(height: AppSpacing.xl),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BentoCard(
                child: Row(
                  children: [
                    PersonAvatar(name: name, size: 62),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name ?? 'Ota-ona'.tr, style: AppTypography.h3),
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            children: [
                              const Icon(
                                CupertinoIcons.checkmark_seal_fill,
                                size: 16,
                                color: Color(0xFF1E93D6),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Telegram orqali tasdiqlangan'.tr,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.slate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SectionLabel('Bu telefon'.tr),
              const MyCodeCard(),
              // Farzand telefonida farzand qo'shish va ulash bo'limi yo'q.
              ValueListenableBuilder<bool>(
                valueListenable: childPhoneLinked,
                builder: (context, linked, _) => linked
                    ? const SizedBox.shrink()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionLabel('Farzandlar va qurilmalar'.tr),
                          BlocBuilder<DashboardCubit, DashboardState>(
                            builder: (context, state) {
                              final children = state is DashboardLoaded
                                  ? state.children
                                  : const <ChildProfile>[];
                              return HGroup(
                                rows: [
                                  for (final (i, c) in children.indexed)
                                    HRow(
                                      icon:
                                          CupertinoIcons.device_phone_portrait,
                                      tone: PersonAvatar.toneAt(i),
                                      label: c.name,
                                      value: presenceLabel(c),
                                      onTap: () => openChildDevices(
                                        context,
                                        childId: c.id,
                                        childName: c.name,
                                      ),
                                    ),
                                  HRow(
                                    icon: CupertinoIcons.person_badge_plus_fill,
                                    tone: BadgeTone.green,
                                    label: 'Farzand qo‘shish'.tr,
                                    onTap: () => startAddChild(context),
                                  ),
                                  HRow(
                                    icon: CupertinoIcons.question_circle_fill,
                                    tone: BadgeTone.violet,
                                    label:
                                        'Farzand telefonini qanday ulash?'.tr,
                                    onTap: () => showKidsAppHelp(context),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
              ),
              SectionLabel('Ilova'.tr),
              HGroup(
                rows: [
                  soon(
                    CupertinoIcons.bell_fill,
                    BadgeTone.orange,
                    'Bildirishnomalar'.tr,
                    'Qaysi signallar telefoningizga kelishini tanlaysiz.'.tr,
                  ),
                  HRow(
                    icon: CupertinoIcons.textformat,
                    tone: BadgeTone.blue,
                    label: 'Ilova tili'.tr,
                    value: AppSettings.instance.lang.title,
                    onTap: () => _pickLang(context),
                  ),
                  HRow(
                    icon: CupertinoIcons.moon_fill,
                    tone: BadgeTone.violet,
                    label: 'Mavzu'.tr,
                    value: _themeLabel(AppSettings.instance.themeMode),
                    onTap: () => _pickTheme(context),
                  ),
                  soon(
                    CupertinoIcons.chat_bubble_2_fill,
                    BadgeTone.cyan,
                    'Yordam'.tr,
                    'Savollaringizga Telegram orqali javob beramiz.'.tr,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              BentoCard(
                onTap: () => _logout(context),
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  'Hisobdan chiqish'.tr,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: AppColors.crimson,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Hushyor $appVersion',
                textAlign: TextAlign.center,
                style: AppTypography.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
