// Ota-ona bosh sahifasi (HUSHYOR.md §13.7.8, §3.1.4).
//
// Bitta ekranga sig'adi (scroll yo'q): ekran vaqti grafigi, bugungi holat,
// eng ko'p ishlatilgan ilovalar va tezkor amallar.
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/empty_state.dart';
import 'package:hushyor/core/widgets/floating_nav_bar.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/h_sheet.dart';
import 'package:hushyor/core/widgets/home_top_bar.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/stat_ring.dart';
import 'package:hushyor/features/children/presentation/add_child_flow.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/child_segment.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/usage_chart.dart';

EdgeInsets _pagePadding(BuildContext context) => EdgeInsets.fromLTRB(
  AppSpacing.lg,
  MediaQuery.viewPaddingOf(context).top + AppSpacing.sm,
  AppSpacing.lg,
  FloatingNavBar.clearance(context),
);

/// Juda kichik ekranlarda kontent siqilib ketmasin: shundan pastda aylanadi.
const double _minContentHeight = 600;

/// Sahifa scroll bo'lmaydi: kontent ekran balandligiga sig'adi. Faqat
/// pastga tortib yangilash (pull-to-refresh) va juda kichik ekran uchun
/// scroll view ichiga o'ralgan.
class _FitScreen extends StatelessWidget {
  const _FitScreen({required this.child, this.scrollable = true});

  final Widget child;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        physics: scrollable
            ? const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              )
            : const NeverScrollableScrollPhysics(),
        padding: _pagePadding(context),
        child: SizedBox(
          height: math.max(
            box.maxHeight - _pagePadding(context).vertical,
            _minContentHeight,
          ),
          child: child,
        ),
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    required this.parentName,
    required this.onOpenSettings,
    required this.onOpenApps,
    super.key,
  });

  final String? parentName;
  final VoidCallback onOpenSettings;

  /// Pastki menyudagi "Ilovalar" bo'limini ochadi.
  final VoidCallback onOpenApps;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final cubit = context.read<DashboardCubit>();
        return switch (state) {
          DashboardLoading() => const _DashboardSkeleton(),
          DashboardError() => EmptyState(
            icon: CupertinoIcons.wifi_slash,
            tone: BadgeTone.orange,
            title: 'Ma’lumot yuklanmadi',
            text: 'Internet aloqasini tekshirib, qayta urinib ko‘ring.',
            actionLabel: 'Qayta urinish',
            onAction: cubit.load,
          ),
          DashboardEmpty() => EmptyState(
            icon: CupertinoIcons.person_2_fill,
            title: 'Farzandingizni qo‘shing',
            text:
                'Telefonini ulaganingizdan keyin ekran vaqti va '
                'himoya holati shu yerda ko‘rinadi.',
            actionLabel: 'Farzand qo‘shish',
            onAction: () => startAddChild(context),
          ),
          DashboardLoaded() => RefreshIndicator(
            color: AppColors.brandBlue,
            backgroundColor: AppColors.white,
            edgeOffset: MediaQuery.viewPaddingOf(context).top,
            onRefresh: cubit.load,
            child: _FitScreen(child: _body(context, state)),
          ),
        };
      },
    );
  }

  Widget _body(BuildContext context, DashboardLoaded state) {
    final s = state.summary;
    final cubit = context.read<DashboardCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(
          child: HomeTopBar(
            name: parentName,
            alerts: s.newAlerts,
            onBell: () => showSoonSheet(
              context,
              icon: CupertinoIcons.bell_fill,
              tone: BadgeTone.orange,
              title: 'Signallar',
              text:
                  'Xavfli sayt, yangi ilova yoki vaqt so‘rovi bo‘lsa, '
                  'darhol bilib olasiz.',
            ),
            onAvatar: onOpenSettings,
          ),
        ),
        if (state.children.length > 1) ...[
          const SizedBox(height: AppSpacing.md),
          Reveal(
            order: 1,
            child: ChildSegment(
              children: state.children,
              selectedId: state.selectedId,
              onSelected: cubit.selectChild,
              onAdd: () => startAddChild(context),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: AnimatedOpacity(
            opacity: state.summaryLoading ? 0.4 : 1,
            duration: const Duration(milliseconds: 200),
            child: !s.paired
                ? _NotPaired(
                    childId: state.selectedId,
                    name: state.selected.name,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 11,
                        child: Reveal(
                          order: 2,
                          child: _ScreenTimeCard(summary: s),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Expanded(
                        flex: 9,
                        child: Reveal(
                          order: 3,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _TodayCard(summary: s)),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: _TopAppsCard(
                                  apps: s.topApps,
                                  onTap: onOpenApps,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Reveal(
                        order: 4,
                        child: _QuickActions(onOpenApps: onOpenApps),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

/// Farzandga hali telefon ulanmagan: grafik o'rniga ulash taklifi.
class _NotPaired extends StatelessWidget {
  const _NotPaired({required this.childId, required this.name});

  final String childId;
  final String name;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const IconBadge(icon: CupertinoIcons.device_phone_portrait, size: 64),
          const SizedBox(height: AppSpacing.lg),
          Text(
            '$name telefoni hali ulanmagan',
            textAlign: TextAlign.center,
            style: AppTypography.h3,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Telefonga Hushyor Kids ilovasini o‘rnatib, ulash kodini '
            'kiriting. Shundan keyin ilovalar va ekran vaqti shu yerda '
            'ko‘rinadi.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.xl),
          HButton(
            label: 'Ulash kodini olish',
            icon: CupertinoIcons.link,
            onPressed: () =>
                startPairing(context, childId: childId, childName: name),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text, {this.chevron = false});

  final String text;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.h3.copyWith(
              fontSize: 15.5,
              height: 1.25,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (chevron)
          const Icon(
            CupertinoIcons.chevron_right,
            size: 16,
            color: AppColors.ink,
          ),
      ],
    );
  }
}

class _ScreenTimeCard extends StatelessWidget {
  const _ScreenTimeCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final limit = summary.limitMinutes;
    return BentoCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md + 2,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: _CardTitle('Ekran vaqti taqsimoti')),
              Text(
                limit == null ? 'Limitsiz' : 'Limit: ${formatLimit(limit)}',
                style: AppTypography.caption.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Expanded(child: UsageChart(hours: summary.hours)),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (color, label, minutes) in [
                (AppColors.chartSocial, 'Ijtimoiy', summary.socialMinutes),
                (AppColors.chartGames, 'O‘yinlar', summary.gamesMinutes),
                (AppColors.chartVideo, 'Video', summary.videoMinutes),
                if (summary.otherMinutes > 0)
                  (AppColors.chartOther, 'Boshqa', summary.otherMinutes),
              ])
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _Dot(color),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption,
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Text(
                          formatMinutes(minutes),
                          style: AppTypography.bodySmall.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final limit = summary.limitMinutes;
    final used = limit == null || limit == 0
        ? null
        : summary.screenTimeMinutes / limit;
    final over = (used ?? 0) > 1;
    final color = over ? AppColors.coral : AppColors.green;
    return BentoCard(
      onTap: () => showSoonSheet(
        context,
        icon: CupertinoIcons.chart_pie_fill,
        title: 'Bugungi holat',
        text: 'Kun davomidagi ekran vaqti va limitlar tafsiloti.',
      ),
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Column(
        children: [
          const _CardTitle('Bugungi holat', chevron: true),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => Center(
                child: StatRings(
                  size: math.min(box.maxWidth, box.maxHeight),
                  rings: [RingData(value: used ?? 0, color: color)],
                  child: const Icon(
                    CupertinoIcons.device_phone_portrait,
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                over
                    ? CupertinoIcons.exclamationmark_circle_fill
                    : CupertinoIcons.checkmark_alt_circle_fill,
                size: 18,
                color: color,
              ),
              const SizedBox(width: 5),
              Text(
                over ? 'Oshib ketdi' : 'Normal',
                style: AppTypography.bodySmall.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Text(
            limit == null
                ? 'Limit qo‘yilmagan'
                : over
                ? 'Limitdan ortiq'
                : 'Limit doirasida',
            style: AppTypography.caption.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _TopAppsCard extends StatelessWidget {
  const _TopAppsCard({required this.apps, required this.onTap});

  final List<AppUsage> apps;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final top = apps.take(3).toList();
    // Chiziqlar bir-biriga nisbatan: eng ko'pi deyarli to'la.
    final max = top.isEmpty ? 1 : top.first.minutes * 1.15;
    return BentoCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardTitle('Eng ko‘p ishlatilgan', chevron: true),
          if (top.isEmpty)
            const Expanded(
              child: Center(
                child: Text('Hali ma’lumot yo‘q', style: AppTypography.caption),
              ),
            ),
          for (final a in top)
            Expanded(
              child: Row(
                children: [
                  AppIcon(name: a.name, size: 32, iconBase64: a.iconBase64),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                a.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              formatMinutes(a.minutes),
                              style: AppTypography.caption.copyWith(
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        _Bar(value: a.minutes / max),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => LinearProgressIndicator(
        value: v,
        minHeight: 5,
        borderRadius: AppRadii.pill,
        backgroundColor: AppColors.hairline,
        color: AppColors.chartSocial,
      ),
    );
  }
}

/// Tezkor amallar: Ilovalar, Kun tartibi, Cheklovlar, Joylashuv.
class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onOpenApps});

  final VoidCallback onOpenApps;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        CupertinoIcons.square_grid_2x2,
        AppColors.cobalt,
        'Ilovalar',
        'Har ilovaga kunlik vaqt belgilaysiz yoki uni butunlay bloklaysiz.',
      ),
      (
        CupertinoIcons.calendar,
        AppColors.cobalt,
        'Kun tartibi',
        'Uyqu, dars va oila vaqtida telefon o‘zi cheklanadi.',
      ),
      (
        CupertinoIcons.nosign,
        AppColors.crimson,
        'Cheklovlar',
        'Kattalar uchun va qimor saytlari avtomatik bloklanadi, '
            'telefonni masofadan qulflaysiz.',
      ),
      (
        CupertinoIcons.location,
        AppColors.cobalt,
        'Joylashuv',
        'Farzandingiz qayerdaligini va kun davomida borgan joylarini '
            'xaritada ko‘rasiz.',
      ),
    ];
    return Row(
      children: [
        for (final (i, (icon, color, label, text)) in items.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: BentoCard(
              onTap: i == 0
                  ? onOpenApps
                  : () => showSoonSheet(
                      context,
                      icon: icon,
                      tone: color == AppColors.crimson
                          ? BadgeTone.crimson
                          : BadgeTone.blue,
                      title: label,
                      text: text,
                    ),
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.md,
                horizontal: AppSpacing.xs,
              ),
              child: Column(
                children: [
                  Icon(icon, size: 24, color: color),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Yuklanish holati — kartalar shaklidagi miltillovchi skeleton (§12.4).
class _DashboardSkeleton extends StatefulWidget {
  const _DashboardSkeleton();

  @override
  State<_DashboardSkeleton> createState() => _DashboardSkeletonState();
}

class _DashboardSkeletonState extends State<_DashboardSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.5,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Widget _box(double h, {double? w, double r = 24}) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      height: h,
      width: w ?? double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(r),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _pulse,
      child: _FitScreen(
        scrollable: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _box(44, w: 150, r: 14),
            const SizedBox(height: AppSpacing.md),
            Expanded(flex: 11, child: _box(double.infinity)),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              flex: 9,
              child: Row(
                children: [
                  Expanded(child: _box(double.infinity)),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: _box(double.infinity)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _box(72),
          ],
        ),
      ),
    );
  }
}
