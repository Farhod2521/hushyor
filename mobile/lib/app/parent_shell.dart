// Parent asosiy qobig'i: suzuvchi pastki menyu bilan 4 tab (HUSHYOR.md §13.7).
// Bosh sahifa · Signallar · Ilovalar · Sozlamalar
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/empty_state.dart';
import 'package:hushyor/core/widgets/floating_nav_bar.dart';
import 'package:hushyor/core/widgets/h_button.dart';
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

  static const _items = [
    FloatingNavItem(icon: Icons.home_rounded, label: 'Bosh sahifa'),
    FloatingNavItem(icon: Icons.notifications_rounded, label: 'Signallar'),
    FloatingNavItem(icon: Icons.grid_view_rounded, label: 'Ilovalar'),
    FloatingNavItem(icon: Icons.settings_rounded, label: 'Sozlamalar'),
  ];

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
      create: (ctx) =>
          DashboardCubit(ctx.read<DashboardRepository>())..load(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          extendBody: true,
          body: SafeArea(
            bottom: false,
            child: IndexedStack(
              index: _index,
              children: [
                DashboardPage(
                  parentName: _parentName,
                  onOpenAlerts: () => _go(1),
                ),
                const _SoonTab(
                  title: 'Signallar',
                  icon: Icons.notifications_rounded,
                ),
                const _SoonTab(
                  title: 'Ilovalar',
                  icon: Icons.grid_view_rounded,
                ),
                _SettingsTab(name: _parentName),
              ],
            ),
          ),
          bottomNavigationBar: FloatingNavBar(
            items: _items,
            currentIndex: _index,
            onTap: _go,
          ),
        ),
      ),
    );
  }
}

class _SoonTab extends StatelessWidget {
  const _SoonTab({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            0,
          ),
          child: Text(title, style: AppTypography.h1),
        ),
        Expanded(
          child: EmptyState(
            icon: icon,
            text: "Bu bo'lim tez kunda qo'shiladi",
          ),
        ),
      ],
    );
  }
}

class _SettingsTab extends StatelessWidget {
  const _SettingsTab({required this.name});

  final String? name;

  Future<void> _logout(BuildContext context) async {
    final router = GoRouter.of(context);
    await context.read<ApiClient>().logout();
    router.go('/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        120,
      ),
      children: [
        const Text('Sozlamalar', style: AppTypography.h1),
        const SizedBox(height: AppSpacing.xxl),
        Container(
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: AppColors.lavender,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  (name?.isNotEmpty ?? false) ? name![0].toUpperCase() : '?',
                  style: AppTypography.h3.copyWith(color: AppColors.cobalt),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name ?? 'Ota-ona', style: AppTypography.h3),
                    Text(
                      'Telegram orqali kirgan',
                      style: AppTypography.bodySmall
                          .copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        HButton(
          label: 'Chiqish',
          variant: HButtonVariant.danger,
          onPressed: () => _logout(context),
        ),
      ],
    );
  }
}
