// "Ilovalar" bo'limi (pastki menyu): tepada ikki tab —
// 1) Ilovalar: tanlangan farzand qurilmasidagi ilovalar va cheklovlar;
// 2) Farzandlar: farzandlar ro'yxati va bugungi faoliyati.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/empty_state.dart';
import 'package:hushyor/core/widgets/floating_nav_bar.dart';
import 'package:hushyor/core/widgets/h_sheet.dart';
import 'package:hushyor/core/widgets/home_top_bar.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/features/apps/domain/app_rule.dart';
import 'package:hushyor/features/apps/presentation/apps_cubit.dart';
import 'package:hushyor/features/apps/presentation/apps_tab.dart';
import 'package:hushyor/features/apps/presentation/children_tab.dart';
import 'package:hushyor/features/children/presentation/add_child_flow.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';

class AppsPage extends StatelessWidget {
  const AppsPage({
    required this.parentName,
    required this.onOpenSettings,
    this.refreshKey = 0,
    super.key,
  });

  final String? parentName;
  final VoidCallback onOpenSettings;

  /// O'zgarsa, ilovalar ro'yxati serverdan qayta olinadi (tab ochilganda).
  final int refreshKey;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) {
        final cubit = AppsCubit(ctx.read<AppsRepository>());
        final d = ctx.read<DashboardCubit>().state;
        if (d is DashboardLoaded) cubit.load(d.selectedId);
        return cubit;
      },
      // Farzand almashsa, uning ilovalari yuklanadi.
      child: BlocListener<DashboardCubit, DashboardState>(
        listenWhen: (a, b) =>
            b is DashboardLoaded &&
            (a is! DashboardLoaded || a.selectedId != b.selectedId),
        listener: (context, d) =>
            context.read<AppsCubit>().load((d as DashboardLoaded).selectedId),
        child: _AppsView(
          parentName: parentName,
          onOpenSettings: onOpenSettings,
          refreshKey: refreshKey,
        ),
      ),
    );
  }
}

class _AppsView extends StatefulWidget {
  const _AppsView({
    required this.parentName,
    required this.onOpenSettings,
    required this.refreshKey,
  });

  final String? parentName;
  final VoidCallback onOpenSettings;
  final int refreshKey;

  @override
  State<_AppsView> createState() => _AppsViewState();
}

class _AppsViewState extends State<_AppsView> {
  int _tab = 0;

  @override
  void didUpdateWidget(covariant _AppsView old) {
    super.didUpdateWidget(old);
    if (old.refreshKey != widget.refreshKey) {
      final d = context.read<DashboardCubit>().state;
      if (d is DashboardLoaded) {
        unawaited(context.read<AppsCubit>().load(d.selectedId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, d) => switch (d) {
        DashboardLoading() => const Center(child: CupertinoActivityIndicator()),
        DashboardError() => EmptyState(
          icon: CupertinoIcons.wifi_slash,
          tone: BadgeTone.orange,
          title: 'Ma’lumot yuklanmadi'.tr,
          text: 'Internet aloqasini tekshirib, qayta urinib ko‘ring.'.tr,
          actionLabel: 'Qayta urinish'.tr,
          onAction: context.read<DashboardCubit>().load,
        ),
        DashboardEmpty() => EmptyState(
          icon: CupertinoIcons.person_2_fill,
          title: 'Farzandingizni qo‘shing'.tr,
          text: 'Telefonini ulaganingizdan keyin ilovalari shu yerda ko‘rinadi.'
              .tr,
          actionLabel: 'Farzand qo‘shish'.tr,
          onAction: () => addChildSoon(context),
        ),
        DashboardLoaded() => _loaded(context, d),
      },
    );
  }

  Widget _loaded(BuildContext context, DashboardLoaded d) {
    final child = d.selected;
    return RefreshIndicator(
      color: AppColors.brandBlue,
      backgroundColor: AppColors.white,
      edgeOffset: MediaQuery.viewPaddingOf(context).top,
      onRefresh: () async {
        await context.read<DashboardCubit>().load();
        if (context.mounted) {
          await context.read<AppsCubit>().load(d.selectedId);
        }
      },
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
            name: widget.parentName,
            alerts: d.summary.newAlerts,
            onBell: () => showSoonSheet(
              context,
              icon: CupertinoIcons.bell_fill,
              tone: BadgeTone.orange,
              title: 'Signallar'.tr,
              text:
                  'Xavfli sayt, yangi ilova yoki vaqt so‘rovi bo‘lsa, '
                          'darhol bilib olasiz.'
                      .tr,
            ),
            onAvatar: widget.onOpenSettings,
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ilovalar'.tr,
                      style: AppTypography.h1.copyWith(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _tab == 0
                          ? trf('{0} qurilmasidagi ilovalar va cheklovlar', [
                              child.name,
                            ])
                          : 'Farzandlaringiz va bugungi faoliyati'.tr,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
              if (_tab == 0 && d.children.length > 1) ...[
                const SizedBox(width: AppSpacing.sm),
                _ChildPicker(state: d),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _TabSwitch(
            labels: ['Ilovalar'.tr, 'Farzandlar'.tr],
            icons: const [
              CupertinoIcons.square_grid_2x2_fill,
              CupertinoIcons.person_2_fill,
            ],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: AppSpacing.lg),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            child: _tab == 0
                ? AppsTab(key: const ValueKey('apps'), dashboard: d)
                : ChildrenTab(
                    key: const ValueKey('children'),
                    dashboard: d,
                    onOpenApps: () => setState(() => _tab = 0),
                  ),
          ),
        ],
      ),
    );
  }
}

void addChildSoon(BuildContext context) => startAddChild(context);

/// Ikki bo'limli almashtirgich: oq "tabletka" tanlangan tab ostiga suriladi.
class _TabSwitch extends StatelessWidget {
  const _TabSwitch({
    required this.labels,
    required this.icons,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final List<IconData> icons;
  final int index;
  final ValueChanged<int> onChanged;

  static const double _height = 50;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.segment,
        borderRadius: BorderRadius.circular(_height / 2),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / labels.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                left: w * index,
                width: w,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(_height / 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.cobaltDeep.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, label) in labels.indexed)
                    Expanded(
                      child: Pressable(
                        onTap: () => onChanged(i),
                        selected: i == index,
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icons[i],
                                size: 18,
                                color: i == index
                                    ? AppColors.brandBlue
                                    : AppColors.muted,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                label,
                                style: AppTypography.bodySmall.copyWith(
                                  color: i == index
                                      ? AppColors.ink
                                      : AppColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Tanlangan farzand nomi; bosilsa farzandlar ro'yxati chiqadi.
class _ChildPicker extends StatelessWidget {
  const _ChildPicker({required this.state});

  final DashboardLoaded state;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => _pick(context),
      semanticLabel: trf('Farzandni tanlash: {0}', [state.selected.name]),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.device_phone_portrait, size: 19),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 80),
              child: Text(
                state.selected.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(CupertinoIcons.chevron_down, size: 15),
          ],
        ),
      ),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final cubit = context.read<DashboardCubit>();
    final id = await showOptionsSheet<String>(
      context,
      title: 'Farzandni tanlang'.tr,
      options: [
        for (final (i, c) in state.children.indexed)
          SheetOption(
            value: c.id,
            label: c.name,
            leading: PersonAvatar(
              name: c.name,
              size: 34,
              tone: PersonAvatar.toneAt(i),
            ),
            selected: c.id == state.selectedId,
          ),
      ],
    );
    if (id != null) await cubit.selectChild(id);
  }
}

class SheetOption<T> {
  const SheetOption({
    required this.value,
    required this.label,
    this.leading,
    this.color,
    this.selected = false,
  });

  final T value;
  final String label;
  final Widget? leading;
  final Color? color;
  final bool selected;
}

/// Oddiy tanlov varag'i: sarlavha va bosiladigan qatorlar.
Future<T?> showOptionsSheet<T>(
  BuildContext context, {
  required String title,
  required List<SheetOption<T>> options,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  elevation: 0,
  backgroundColor: Colors.transparent,
  barrierColor: AppColors.ink.withValues(alpha: 0.4),
  builder: (ctx) => SafeArea(
    minimum: const EdgeInsets.all(AppSpacing.md),
    child: Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.segment,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(title, style: AppTypography.h3),
          ),
          const SizedBox(height: AppSpacing.sm),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                for (final o in options)
                  Pressable(
                    onTap: () => Navigator.of(ctx).pop(o.value),
                    selected: o.selected,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          if (o.leading != null) ...[
                            o.leading!,
                            const SizedBox(width: AppSpacing.md),
                          ],
                          Expanded(
                            child: Text(
                              o.label,
                              style: AppTypography.body.copyWith(
                                color: o.color ?? AppColors.ink,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (o.selected)
                            Icon(
                              CupertinoIcons.checkmark_alt,
                              color: AppColors.brandBlue,
                              size: 22,
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
);

/// Farzand holati: "Onlayn", "5 daq oldin", "1 soat oldin".
String presenceLabel(ChildProfile c) {
  final m = c.lastSeenMinutes;
  if (m == null) return 'Ulanmagan'.tr;
  if (c.isOnline) return 'Onlayn'.tr;
  if (m < 60) return trf('{0} daq oldin', [m]);
  if (m < 1440) return trf('{0} soat oldin', [m ~/ 60]);
  return trf('{0} kun oldin', [m ~/ 1440]);
}
