// Parent asosiy qobig'i: suzuvchi pastki menyu bilan 4 tab (HUSHYOR.md §13.7).
// Bosh sahifa · Signallar · Ilovalar · Sozlamalar
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/empty_state.dart';
import 'package:hushyor/core/widgets/floating_nav_bar.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/h_sheet.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_page.dart';

class ParentShell extends StatefulWidget {
  const ParentShell({super.key});

  @override
  State<ParentShell> createState() => _ParentShellState();
}

class _ParentShellState extends State<ParentShell> {
  int _index = 0;
  String? _parentName;

  /// Kontent status bar ostiga kirganmi (har tab uchun alohida).
  final Set<int> _scrolledTabs = {};

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final scrolled = n.metrics.pixels > 6;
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
    context.read<ApiClient>().firstName.then((name) {
      if (mounted) setState(() => _parentName = name);
    });
  }

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => DashboardCubit(ctx.read<DashboardRepository>())..load(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        // Android "orqaga": avval bosh sahifaga qaytadi.
        child: PopScope(
          canPop: _index == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _go(0);
          },
          child: Scaffold(
            extendBody: true,
            body: SoftBackground(
              child: Stack(
                children: [
                  NotificationListener<ScrollNotification>(
                    onNotification: _onScroll,
                    child: IndexedStack(
                      index: _index,
                      children: [
                        DashboardPage(
                          parentName: _parentName,
                          onOpenAlerts: () => _go(1),
                          onOpenApps: () => _go(2),
                          onOpenSettings: () => _go(3),
                        ),
                        const _SoonTab(
                          title: 'Signallar',
                          icon: CupertinoIcons.bell_fill,
                          tone: BadgeTone.orange,
                          headline: 'Muhim xabarlar shu yerda',
                          text:
                              'Xavfli sayt, yangi ilova yoki vaqt so‘rovi '
                              'bo‘lsa, darhol bilib olasiz.',
                        ),
                        const _SoonTab(
                          title: 'Ilovalar',
                          icon: CupertinoIcons.square_grid_2x2_fill,
                          tone: BadgeTone.violet,
                          headline: 'Har ilovaga o‘z limiti',
                          text:
                              'Kunlik vaqtni belgilaysiz yoki ilovani '
                              'butunlay bloklaysiz.',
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
            bottomNavigationBar:
                BlocSelector<DashboardCubit, DashboardState, int>(
                  selector: (s) =>
                      s is DashboardLoaded ? s.summary.newAlerts : 0,
                  builder: (context, alerts) => FloatingNavBar(
                    currentIndex: _index,
                    onTap: _go,
                    items: [
                      const FloatingNavItem(
                        icon: CupertinoIcons.house,
                        activeIcon: CupertinoIcons.house_fill,
                        label: 'Bosh sahifa',
                      ),
                      FloatingNavItem(
                        icon: CupertinoIcons.bell,
                        activeIcon: CupertinoIcons.bell_fill,
                        label: 'Signallar',
                        badge: alerts,
                      ),
                      const FloatingNavItem(
                        icon: CupertinoIcons.square_grid_2x2,
                        activeIcon: CupertinoIcons.square_grid_2x2_fill,
                        label: 'Ilovalar',
                      ),
                      const FloatingNavItem(
                        icon: CupertinoIcons.gear,
                        activeIcon: CupertinoIcons.gear_solid,
                        label: 'Sozlamalar',
                      ),
                    ],
                  ),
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

class _SoonTab extends StatelessWidget {
  const _SoonTab({
    required this.title,
    required this.icon,
    required this.tone,
    required this.headline,
    required this.text,
  });

  final String title;
  final IconData icon;
  final BadgeTone tone;
  final String headline;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: FloatingNavBar.clearance(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TabTitle(title),
          Expanded(
            child: EmptyState(
              icon: icon,
              tone: tone,
              chip: 'Tez kunda',
              title: headline,
              text: text,
            ),
          ),
        ],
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
      title: 'Hisobdan chiqasizmi?',
      text: 'Qayta kirish uchun Telegram orqali tasdiqlash kerak bo‘ladi.',
      actionLabel: 'Chiqish',
      actionVariant: HButtonVariant.danger,
      cancelLabel: 'Bekor qilish',
    );
    if (!ok) return;
    await api.logout();
    router.go('/onboarding');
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
        const _TabTitle('Sozlamalar'),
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
                          Text(name ?? 'Ota-ona', style: AppTypography.h3),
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
                                  'Telegram orqali tasdiqlangan',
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
              const SectionLabel('Ilova'),
              HGroup(
                rows: [
                  soon(
                    CupertinoIcons.bell_fill,
                    BadgeTone.orange,
                    'Bildirishnomalar',
                    'Qaysi signallar telefoningizga kelishini tanlaysiz.',
                  ),
                  soon(
                    CupertinoIcons.textformat,
                    BadgeTone.blue,
                    'Til',
                    'Ilovani rus tilida ham ishlatish mumkin bo‘ladi.',
                    value: 'O‘zbekcha',
                  ),
                  soon(
                    CupertinoIcons.chat_bubble_2_fill,
                    BadgeTone.cyan,
                    'Yordam',
                    'Savollaringizga Telegram orqali javob beramiz.',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              BentoCard(
                onTap: () => _logout(context),
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  'Hisobdan chiqish',
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: AppColors.crimson,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const Text(
                'Hushyor 0.1.0',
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
