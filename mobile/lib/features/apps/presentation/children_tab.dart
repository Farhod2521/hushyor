// "Farzandlar" tabi: farzandlar kartalari, tanlangan farzandning bugungi
// faoliyati, eng ko'p ishlatilgan ilovalar va tezkor amallar.
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/h_sheet.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/features/apps/domain/app_rule.dart';
import 'package:hushyor/features/apps/presentation/apps_cubit.dart';
import 'package:hushyor/features/apps/presentation/apps_page.dart';
import 'package:hushyor/features/apps/presentation/apps_tab.dart';
import 'package:hushyor/features/apps/presentation/widgets/mini_bars.dart';
import 'package:hushyor/features/children/presentation/add_child_flow.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';

class ChildrenTab extends StatelessWidget {
  const ChildrenTab({
    required this.dashboard,
    required this.onOpenApps,
    super.key,
  });

  final DashboardLoaded dashboard;

  /// "Ilovalar" tabiga o'tadi.
  final VoidCallback onOpenApps;

  @override
  Widget build(BuildContext context) {
    final d = dashboard;
    final overview = switch (context.watch<AppsCubit>().state) {
      AppsLoaded(:final overview) => overview,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Farzandlarim'.tr,
                style: AppTypography.h2.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            Pressable(
              onTap: () => addChildSoon(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: AppRadii.pill,
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.add,
                      size: 17,
                      color: AppColors.brandBlue,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Farzand qo‘shish'.tr,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.brandBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _ChildCards(state: d),
        const SizedBox(height: AppSpacing.lg),
        if (!d.summary.paired) ...[
          HButton(
            label: trf('{0} telefonini ulash', [d.selected.name]),
            icon: CupertinoIcons.link,
            onPressed: () => startPairing(
              context,
              childId: d.selectedId,
              childName: d.selected.name,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        AnimatedOpacity(
          opacity: d.summaryLoading ? 0.4 : 1,
          duration: const Duration(milliseconds: 200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ActivityCard(
                child: d.selected,
                summary: d.summary,
                overview: overview,
              ),
              const SizedBox(height: AppSpacing.md),
              _TopAppsRow(
                apps: overview?.apps ?? const [],
                onSeeAll: onOpenApps,
              ),
              const SizedBox(height: AppSpacing.md),
              _Actions(childName: d.selected.name, onOpenApps: onOpenApps),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChildCards extends StatelessWidget {
  const _ChildCards({required this.state});

  final DashboardLoaded state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DashboardCubit>();
    return LayoutBuilder(
      builder: (context, box) {
        const gap = AppSpacing.sm + 2;
        // Uchtagacha ekranga teng bo'linadi, ko'p bo'lsa yonga suriladi.
        final visible = math.min(3, state.children.length).toDouble();
        final w = state.children.length <= 3
            ? (box.maxWidth - gap * (visible - 1)) / 3
            : (box.maxWidth - gap * 2) / 2.6;
        return SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: state.children.length,
            separatorBuilder: (_, _) => const SizedBox(width: gap),
            itemBuilder: (context, i) {
              final c = state.children[i];
              final selected = c.id == state.selectedId;
              return SizedBox(
                width: w,
                child: Pressable(
                  onTap: () => cubit.selectChild(c.id),
                  selected: selected,
                  semanticLabel: '${c.name}, ${presenceLabel(c)}',
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.mist : AppColors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: selected ? AppColors.brandBlue : AppColors.white,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.cobaltDeep.withValues(alpha: 0.07),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            PersonAvatar(
                              name: c.name,
                              size: 52,
                              tone: PersonAvatar.toneAt(i),
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: c.isOnline
                                      ? AppColors.green
                                      : AppColors.muted,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.white,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          c.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          presenceLabel(c),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            fontSize: 11.5,
                            color: c.isOnline
                                ? AppColors.mintText
                                : AppColors.muted,
                            fontWeight: c.isOnline
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.child,
    required this.summary,
    required this.overview,
  });

  final ChildProfile child;
  final DashboardSummary summary;
  final AppsOverview? overview;

  @override
  Widget build(BuildContext context) {
    final screen = summary.screenTimeMinutes;
    final limit = summary.limitMinutes;
    final ratio = limit == null || limit == 0 ? null : screen / limit;
    final left = limit == null ? null : math.max(0, limit - screen);
    final change = summary.changePercent;
    final faint = AppColors.onBrand.withValues(alpha: 0.75);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.chartSocial, AppColors.brandBlueDeep],
        ),
        borderRadius: BentoCard.radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlue.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  trf('{0} — bugungi faoliyat', [child.name]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.onBrand,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: child.isOnline
                      ? AppColors.greenSoft
                      : AppColors.onBrand.withValues(alpha: 0.2),
                  borderRadius: AppRadii.pill,
                ),
                child: Text(
                  presenceLabel(child),
                  style: AppTypography.caption.copyWith(
                    fontSize: 11,
                    color: child.isOnline
                        ? AppColors.mintText
                        : AppColors.onBrand,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          CupertinoIcons.device_phone_portrait,
                          size: 15,
                          color: faint,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Ekran vaqti'.tr,
                          style: AppTypography.caption.copyWith(color: faint),
                        ),
                      ],
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatMinutes(screen),
                        style: AppTypography.display.copyWith(
                          fontSize: 30,
                          height: 1.2,
                          letterSpacing: -1,
                          color: AppColors.onBrand,
                        ),
                      ),
                    ),
                    if (change != null && change != 0)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: ChangeChip(percent: change, onDark: true),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        limit == null
                            ? 'Kunlik limit yo‘q'.tr
                            : trf('Kunlik limit: {0}', [formatLimit(limit)]),
                        style: AppTypography.caption.copyWith(
                          color: AppColors.onBrand,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (ratio != null)
                        Row(
                          children: [
                            Expanded(
                              child: ProgressLine(
                                value: ratio,
                                over: ratio > 1,
                                color: AppColors.mint,
                                track: AppColors.onBrand.withValues(
                                  alpha: 0.25,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              '${(ratio * 100).round()}%',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.onBrand,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MiniBars(
            hours: summary.hours,
            height: 40,
            color: AppColors.onBrand.withValues(alpha: 0.45),
            peakColor: AppColors.mint,
            labelColor: faint,
          ),
          const SizedBox(height: AppSpacing.md),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, (icon, tone, label, value)) in [
                  (
                    CupertinoIcons.square_grid_2x2,
                    BadgeTone.blue,
                    'Faol ilovalar'.tr,
                    overview == null
                        ? '—'
                        : trf('{0} ta', [overview!.activeApps]),
                  ),
                  (
                    CupertinoIcons.nosign,
                    BadgeTone.crimson,
                    'Bloklangan urinishlar'.tr,
                    overview == null
                        ? '—'
                        : trf('{0} ta', [overview!.blockedAttempts]),
                  ),
                  (
                    CupertinoIcons.hourglass,
                    BadgeTone.blue,
                    'Qolgan vaqt'.tr,
                    left == null ? '—' : formatMinutes(left),
                  ),
                ].indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.sm + 2),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(icon, size: 16, color: tone.deep),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  label,
                                  maxLines: 2,
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 10.5,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            value,
                            maxLines: 1,
                            style: AppTypography.bodySmall.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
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

class _TopAppsRow extends StatelessWidget {
  const _TopAppsRow({required this.apps, required this.onSeeAll});

  final List<AppRule> apps;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final top = [...apps]..sort((a, b) => b.minutes.compareTo(a.minutes));
    final shown = top.where((a) => a.minutes > 0).take(4).toList();
    final max = shown.isEmpty ? 1 : shown.first.minutes * 1.1;
    return BentoCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md + 2,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Eng ko‘p ishlatilgan ilovalar'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Pressable(
                onTap: onSeeAll,
                child: Row(
                  children: [
                    Text(
                      'Barchasi'.tr,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.brandBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Icon(
                      CupertinoIcons.chevron_right,
                      size: 14,
                      color: AppColors.brandBlue,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                'Bugun hali ilova ishlatilmagan'.tr,
                textAlign: TextAlign.center,
                style: AppTypography.caption,
              ),
            )
          else
            Row(
              children: [
                for (final (i, a) in shown.indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppIcon(name: a.name, iconBase64: a.iconBase64),
                        const SizedBox(height: 6),
                        Text(
                          formatMinutes(a.minutes),
                          maxLines: 1,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 5),
                        ProgressLine(value: a.minutes / max, height: 5),
                      ],
                    ),
                  ),
                ],
                // Kam ilova bo'lsa ham ustunlar kengligi bir xil qoladi.
                for (var i = shown.length; i < 4; i++) ...[
                  const SizedBox(width: AppSpacing.md),
                  const Expanded(child: SizedBox()),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.childName, required this.onOpenApps});

  final String childName;
  final VoidCallback onOpenApps;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        CupertinoIcons.pause_circle,
        BadgeTone.blue,
        'Vaqtni to‘xtatish'.tr,
        () => _pause(context),
      ),
      (
        CupertinoIcons.calendar,
        BadgeTone.green,
        'Kun tartibi'.tr,
        () => showSoonSheet(
          context,
          icon: CupertinoIcons.calendar,
          tone: BadgeTone.green,
          title: 'Kun tartibi'.tr,
          text: 'Uyqu, dars va oila vaqtida telefon o‘zi cheklanadi.'.tr,
        ),
      ),
      (
        CupertinoIcons.square_grid_2x2,
        BadgeTone.violet,
        'Ilovalarni boshqarish'.tr,
        onOpenApps,
      ),
      (
        CupertinoIcons.shield,
        BadgeTone.crimson,
        'Cheklovlar'.tr,
        () => showSoonSheet(
          context,
          icon: CupertinoIcons.shield_fill,
          tone: BadgeTone.crimson,
          title: 'Cheklovlar'.tr,
          text:
              'Kattalar uchun va qimor saytlari avtomatik bloklanadi, '
                      'ilova o‘rnatish ruxsat bilan bo‘ladi.'
                  .tr,
        ),
      ),
    ];
    return Row(
      children: [
        for (final (i, (icon, tone, label, onTap)) in items.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Pressable(
              onTap: onTap,
              child: Container(
                height: 98,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: tone.deep.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tone.deep.withValues(alpha: 0.12)),
                ),
                child: Column(
                  children: [
                    IconBadge(icon: icon, tone: tone, size: 32),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: AppTypography.caption.copyWith(
                          fontSize: 11.5,
                          height: 1.2,
                          color: AppColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _pause(BuildContext context) async {
    final cubit = context.read<DashboardCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showHSheet(
      context,
      icon: CupertinoIcons.pause_circle_fill,
      title: trf('{0} telefonini to‘xtatasizmi?', [childName]),
      text: 'Telefon darhol qulflanadi. Qo‘ng‘iroq va SMS ishlayveradi.'.tr,
      actionLabel: 'To‘xtatish'.tr,
      actionVariant: HButtonVariant.danger,
      cancelLabel: 'Bekor qilish'.tr,
    );
    if (!ok) return;
    final result = await cubit.lockNow();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            result == LockResult.sent
                ? 'Qulflash buyrug‘i yuborildi'.tr
                : 'Buyruqni yuborib bo‘lmadi'.tr,
          ),
        ),
      );
  }
}
