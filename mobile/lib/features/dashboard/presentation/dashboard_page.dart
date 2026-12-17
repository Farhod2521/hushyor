// Ota-ona bosh sahifasi (HUSHYOR.md §13.7.8, §3.1.4).
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/child_avatar_switcher.dart';
import 'package:hushyor/core/widgets/empty_state.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/stat_ring.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    required this.parentName,
    required this.onOpenAlerts,
    super.key,
  });

  final String? parentName;
  final VoidCallback onOpenAlerts;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final cubit = context.read<DashboardCubit>();
        return switch (state) {
          DashboardLoading() => const _DashboardSkeleton(),
          DashboardError() => EmptyState(
              icon: Icons.wifi_off_rounded,
              text: "Ma'lumotni yuklab bo'lmadi",
              actionLabel: 'Qayta urinish',
              onAction: cubit.load,
            ),
          DashboardEmpty() => EmptyState(
              icon: Icons.family_restroom_rounded,
              text: "Hali farzand qo'shilmagan.\n"
                  "Boshlash uchun farzandingizni qo'shing.",
              actionLabel: "Farzand qo'shish",
              onAction: () => _soon(context),
            ),
          DashboardLoaded() => RefreshIndicator(
              color: AppColors.cobalt,
              onRefresh: cubit.load,
              child: _DashboardBody(
                state: state,
                parentName: parentName,
                onOpenAlerts: onOpenAlerts,
              ),
            ),
        };
      },
    );
  }
}

void _soon(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text('Tez kunda'),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(16, 0, 16, 100),
      ),
    );
}

const _avatarEmoji = {'boy': '👦', 'girl': '👧'};
const _avatarColors = [
  AppColors.lavender,
  AppColors.coralSoft,
  AppColors.mint,
];

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({
    required this.state,
    required this.parentName,
    required this.onOpenAlerts,
  });

  final DashboardLoaded state;
  final String? parentName;
  final VoidCallback onOpenAlerts;

  @override
  Widget build(BuildContext context) {
    final s = state.summary;
    final cubit = context.read<DashboardCubit>();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      // Pastdagi suzuvchi menyu uchun joy.
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        120,
      ),
      children: [
        _Header(
          name: parentName,
          hasAlerts: s.newAlerts > 0,
          onBell: onOpenAlerts,
        ),
        const SizedBox(height: AppSpacing.xl),
        ChildAvatarSwitcher(
          items: [
            for (final (i, c) in state.children.indexed)
              AvatarItem(
                id: c.id,
                name: c.name,
                emoji: _avatarEmoji[c.avatar] ?? '🙂',
                color: _avatarColors[i % _avatarColors.length],
              ),
          ],
          selectedId: state.selectedId,
          onSelected: cubit.selectChild,
          onAdd: () => _soon(context),
        ),
        const SizedBox(height: AppSpacing.lg),
        AnimatedOpacity(
          opacity: state.summaryLoading ? 0.45 : 1,
          duration: const Duration(milliseconds: 200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ScreenTimeHero(summary: s),
              const SizedBox(height: AppSpacing.md),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _HalfCard(
                        color: AppColors.lavender,
                        icon: Icons.bar_chart_rounded,
                        iconColor: AppColors.cobalt,
                        label: "Eng ko'p",
                        title: s.topApp?.name ?? '—',
                        value: s.topApp == null
                            ? "Ma'lumot yo'q"
                            : formatMinutes(s.topApp!.minutes),
                        onTap: () => _soon(context),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _HalfCard(
                        color: AppColors.coralSoft,
                        icon: Icons.notifications_active_rounded,
                        iconColor: AppColors.coral,
                        label: 'Signallar',
                        title: s.newAlerts == 0
                            ? "Yangi yo'q"
                            : '${s.newAlerts} ta yangi',
                        value: s.newAlerts == 0 ? 'Hammasi joyida' : "Ko'rish",
                        onTap: onOpenAlerts,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Align(
                alignment: Alignment.centerLeft,
                child: _ProtectionChip(
                  ok: s.protectionOk,
                  onTap: () => _soon(context),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const Text('Boshqaruv', style: AppTypography.h3),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.location_on_rounded,
                      label: 'Joylashuv',
                      onTap: () => _soon(context),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.schedule_rounded,
                      label: 'Kun tartibi',
                      onTap: () => _soon(context),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.language_rounded,
                      label: 'Sayt filtri',
                      onTap: () => _soon(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              HButton(
                label: '🔒  Telefonni qulflash',
                variant: HButtonVariant.danger,
                onPressed: () => _confirmLock(context, state.selected.name),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> _confirmLock(BuildContext context, String childName) async {
  final cubit = context.read<DashboardCubit>();
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.bento)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.crimsonSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_rounded,
                color: AppColors.crimson,
                size: 34,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              '$childName telefonini qulflaysizmi?',
              textAlign: TextAlign.center,
              style: AppTypography.h3,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              "Telefon darhol qulflanadi. Qo'ng'iroq va SMS ishlayveradi.",
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: AppSpacing.xxl),
            HButton(
              label: 'Qulflash',
              variant: HButtonVariant.danger,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            const SizedBox(height: AppSpacing.sm),
            HButton(
              label: 'Bekor qilish',
              variant: HButtonVariant.text,
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ],
        ),
      ),
    ),
  );
  if (ok != true) return;
  final result = await cubit.lockNow();
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          result == LockResult.sent
              ? "🔒 Qulflash buyrug'i yuborildi"
              : "Buyruqni yuborib bo'lmadi",
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      ),
    );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.hasAlerts,
    required this.onBell,
  });

  final String? name;
  final bool hasAlerts;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) {
    final greeting = (name == null || name!.isEmpty)
        ? 'Assalomu alaykum 👋'
        : 'Assalomu alaykum,\n$name 👋';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            greeting,
            style: AppTypography.h2.copyWith(letterSpacing: -0.4),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Material(
          color: AppColors.white,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onBell,
            child: SizedBox.square(
              dimension: 52,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.ink,
                    size: 26,
                  ),
                  if (hasAlerts)
                    Positioned(
                      top: 13,
                      right: 14,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.coral,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: AppColors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ScreenTimeHero extends StatelessWidget {
  const _ScreenTimeHero({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final limit = summary.limitMinutes;
    final ratio = limit == null || limit == 0
        ? 0.0
        : summary.screenTimeMinutes / limit;
    return BentoCard(
      color: AppColors.cobalt,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bugungi ekran vaqti',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.lavender,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatMinutes(summary.screenTimeMinutes),
                    style: AppTypography.display.copyWith(
                      color: AppColors.white,
                      fontSize: 44,
                      letterSpacing: -1.2,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.cobaltDeep,
                    borderRadius: AppRadii.pill,
                  ),
                  child: Text(
                    limit == null
                        ? "Limit qo'yilmagan"
                        : 'Limit: ${formatLimit(limit)}',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          StatRing(
            value: ratio,
            label: limit == null ? '—' : '${(ratio * 100).round()}%',
          ),
        ],
      ),
    );
  }
}

class _HalfCard extends StatelessWidget {
  const _HalfCard({
    required this.color,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final Color iconColor;
  final String label;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      color: color,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            label,
            style: AppTypography.caption.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.h3.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
        ],
      ),
    );
  }
}

class _ProtectionChip extends StatelessWidget {
  const _ProtectionChip({required this.ok, required this.onTap});

  final bool ok;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, text) = ok
        ? (AppColors.mint, AppColors.mintText, '🛡  Himoya faol')
        : (AppColors.crimsonSoft, AppColors.crimson, "⚠️  Himoya to'liq emas");
    return Material(
      color: bg,
      borderRadius: AppRadii.pill,
      child: InkWell(
        borderRadius: AppRadii.pill,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm + 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                style: AppTypography.bodySmall.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.chevron_right_rounded, color: fg, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: AppRadii.cardAll,
      child: InkWell(
        borderRadius: AppRadii.cardAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Column(
            children: [
              Icon(icon, color: AppColors.cobalt, size: 26),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yuklanish holati — kartalar shaklidagi skeleton (§12.4).
class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget box(double h, {double? w, BorderRadius? r}) => Container(
          height: h,
          width: w,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: r ?? AppRadii.bentoAll,
          ),
        );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        120,
      ),
      children: [
        box(64, w: 220, r: AppRadii.cardAll),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              box(56, w: 56, r: AppRadii.pill),
              const SizedBox(width: AppSpacing.md),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
        box(170),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(child: box(150)),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: box(150)),
          ],
        ),
      ],
    );
  }
}
