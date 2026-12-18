// Ota-ona bosh sahifasi (HUSHYOR.md §13.7.8, §3.1.4).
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
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/stat_ring.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/child_segment.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/usage_chart.dart';

EdgeInsets _pagePadding(BuildContext context) => EdgeInsets.fromLTRB(
  AppSpacing.lg,
  MediaQuery.viewPaddingOf(context).top + AppSpacing.md,
  AppSpacing.lg,
  FloatingNavBar.clearance(context),
);

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    required this.parentName,
    required this.onOpenAlerts,
    required this.onOpenApps,
    required this.onOpenSettings,
    super.key,
  });

  final String? parentName;
  final VoidCallback onOpenAlerts;
  final VoidCallback onOpenApps;
  final VoidCallback onOpenSettings;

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
            onAction: () => _addChildSoon(context),
          ),
          DashboardLoaded() => RefreshIndicator(
            color: AppColors.brandBlue,
            backgroundColor: AppColors.white,
            edgeOffset: MediaQuery.viewPaddingOf(context).top,
            onRefresh: cubit.load,
            child: _body(context, state),
          ),
        };
      },
    );
  }

  Widget _body(BuildContext context, DashboardLoaded state) {
    final s = state.summary;
    final cubit = context.read<DashboardCubit>();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: _pagePadding(context),
      children: [
        Reveal(
          child: _Header(
            name: parentName,
            alerts: s.newAlerts,
            onBell: onOpenAlerts,
            onAvatar: onOpenSettings,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Reveal(
          order: 1,
          child: ChildSegment(
            children: state.children,
            selectedId: state.selectedId,
            onSelected: cubit.selectChild,
            onAdd: () => _addChildSoon(context),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AnimatedOpacity(
          opacity: state.summaryLoading ? 0.4 : 1,
          duration: const Duration(milliseconds: 200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Reveal(order: 2, child: _ScreenTimeCard(summary: s)),
              const SizedBox(height: AppSpacing.md),
              Reveal(
                order: 3,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 9, child: _TodayCard(summary: s)),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        flex: 11,
                        child: _TopAppsCard(apps: s.topApps, onTap: onOpenApps),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Reveal(order: 4, child: _ProtectionCard(summary: s)),
              const SectionLabel('Boshqaruv'),
              HGroup(
                rows: [
                  HRow(
                    icon: CupertinoIcons.location_solid,
                    tone: BadgeTone.orange,
                    label: 'Joylashuv',
                    value: s.place,
                    onTap: () => showSoonSheet(
                      context,
                      icon: CupertinoIcons.location_solid,
                      tone: BadgeTone.orange,
                      title: 'Joylashuv',
                      text:
                          'Farzandingiz qayerdaligini va kun davomida '
                          'borgan joylarini xaritada ko‘rasiz.',
                    ),
                  ),
                  HRow(
                    icon: CupertinoIcons.moon_fill,
                    tone: BadgeTone.violet,
                    label: 'Kun tartibi',
                    value: s.bedtime == null ? null : 'Uyqu ${s.bedtime}',
                    onTap: () => showSoonSheet(
                      context,
                      icon: CupertinoIcons.moon_fill,
                      tone: BadgeTone.violet,
                      title: 'Kun tartibi',
                      text:
                          'Uyqu, dars va oila vaqtida telefon o‘zi '
                          'cheklanadi.',
                    ),
                  ),
                  HRow(
                    icon: CupertinoIcons.globe,
                    tone: BadgeTone.cyan,
                    label: 'Sayt filtri',
                    value: s.webFilterOn ? 'Yoqilgan' : 'O‘chiq',
                    onTap: () => showSoonSheet(
                      context,
                      icon: CupertinoIcons.globe,
                      tone: BadgeTone.cyan,
                      title: 'Sayt filtri',
                      text:
                          'Kattalar uchun va qimor saytlari avtomatik '
                          'bloklanadi.',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              BentoCard(
                onTap: () => _confirmLock(context, state.selected.name),
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      CupertinoIcons.lock,
                      color: AppColors.crimson,
                      size: 23,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      'Telefonni hozir qulflash',
                      style: AppTypography.body.copyWith(
                        color: AppColors.crimson,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (s.isSample) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Namuna ma’lumotlar. Farzand telefoni ulangach,\n'
                  'bu yerda haqiqiy ko‘rsatkichlar chiqadi.',
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(fontSize: 12.5),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

void _addChildSoon(BuildContext context) => showSoonSheet(
  context,
  icon: CupertinoIcons.person_add_solid,
  title: 'Farzand qo‘shish',
  text: 'Ism va tug‘ilgan yilni kiritib, telefonini kod orqali ulaysiz.',
);

Future<void> _confirmLock(BuildContext context, String childName) async {
  final cubit = context.read<DashboardCubit>();
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showHSheet(
    context,
    icon: CupertinoIcons.lock_fill,
    tone: BadgeTone.crimson,
    title: '$childName telefonini qulflaysizmi?',
    text: 'Telefon darhol qulflanadi. Qo‘ng‘iroq va SMS ishlayveradi.',
    actionLabel: 'Qulflash',
    actionVariant: HButtonVariant.danger,
    cancelLabel: 'Bekor qilish',
  );
  if (!ok) return;
  final result = await cubit.lockNow();
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          result == LockResult.sent
              ? 'Qulflash buyrug‘i yuborildi'
              : 'Buyruqni yuborib bo‘lmadi',
        ),
      ),
    );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.alerts,
    required this.onBell,
    required this.onAvatar,
  });

  final String? name;
  final int alerts;
  final VoidCallback onBell;
  final VoidCallback onAvatar;

  @override
  Widget build(BuildContext context) {
    final hasName = name?.isNotEmpty ?? false;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const BrandMark(),
              const Spacer(),
              Pressable(
                onTap: onBell,
                scale: 0.88,
                semanticLabel: alerts > 0
                    ? 'Signallar, $alerts ta yangi'
                    : 'Signallar',
                child: SizedBox.square(
                  dimension: 48,
                  child: Center(
                    child: CountBadge(
                      count: alerts,
                      child: const Icon(CupertinoIcons.bell, size: 27),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Pressable(
                onTap: onAvatar,
                scale: 0.92,
                semanticLabel: 'Sozlamalar',
                child: PersonAvatar(name: name, size: 44),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            formatDay(DateTime.now()),
            style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 2),
          Text(
            hasName ? 'Assalomu alaykum,\n$name' : 'Assalomu alaykum',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.h1.copyWith(
              fontSize: 29,
              height: 1.16,
              fontWeight: FontWeight.w800,
            ),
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

class _ScreenTimeCard extends StatelessWidget {
  const _ScreenTimeCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final limit = summary.limitMinutes;
    final change = summary.changePercent;
    return BentoCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg + 2,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'BUGUNGI EKRAN VAQTI',
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              Text(
                limit == null ? 'Limitsiz' : 'Limit ${formatLimit(limit)}',
                style: AppTypography.caption.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(
                    begin: 0,
                    end: summary.screenTimeMinutes.toDouble(),
                  ),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => Text(
                    formatMinutes(v.round()),
                    style: AppTypography.display.copyWith(
                      fontSize: 39,
                      height: 1.2,
                      letterSpacing: -1.6,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (change != null && change != 0) ...[
                  const SizedBox(width: AppSpacing.md),
                  _ChangeChip(percent: change),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          UsageChart(hours: summary.hours),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (color, label, minutes) in [
                (
                  AppColors.chartSocial,
                  'Ijtimoiy tarmoq',
                  summary.socialMinutes,
                ),
                (AppColors.chartGames, 'O‘yinlar', summary.gamesMinutes),
                (AppColors.chartVideo, 'Video', summary.videoMinutes),
              ])
                Expanded(
                  flex: color == AppColors.chartSocial ? 13 : 9,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: _Dot(color),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption,
                            ),
                            Text(
                              formatMinutes(minutes),
                              style: AppTypography.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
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

class _ChangeChip extends StatelessWidget {
  const _ChangeChip({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final less = percent < 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: less ? AppColors.greenSoft : AppColors.coralSoft,
        borderRadius: AppRadii.pill,
      ),
      child: Text(
        '${less ? '−' : '+'}${percent.abs()}% kechagidan',
        style: AppTypography.caption.copyWith(
          color: less ? AppColors.mintText : const Color(0xFFB43A1B),
          fontWeight: FontWeight.w600,
        ),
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
    final screen = limit == null || limit == 0
        ? null
        : (summary.screenTimeMinutes / limit * 100).round();
    final over = (screen ?? 0) > 100;
    final rows = [
      ('Limit', screen, over ? AppColors.coral : AppColors.chartSocial),
      ('Uyqu', summary.sleepPercent, AppColors.chartGames),
      ('Himoya', summary.protectionPercent, AppColors.green),
    ];
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardTitle('Bugungi holat'),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: Center(
              child: StatRings(
                size: 118,
                rings: [
                  for (final (_, v, color) in rows)
                    RingData(value: (v ?? 0) / 100, color: color),
                ],
                child: const Icon(
                  CupertinoIcons.device_phone_portrait,
                  size: 21,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final (label, v, color) in rows)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Row(
                children: [
                  _Dot(color),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      label,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  Text(
                    v == null ? '—' : '$v%',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.slate,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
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

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.h3.copyWith(
        fontSize: 16.5,
        height: 1.25,
        fontWeight: FontWeight.w700,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardTitle('Eng ko‘p ishlatilgan'),
          const SizedBox(height: AppSpacing.xs),
          if (top.isEmpty)
            const Expanded(
              child: Center(
                child: Text('Hali ma’lumot yo‘q', style: AppTypography.caption),
              ),
            ),
          for (final (i, a) in top.indexed) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.hairline),
            Expanded(
              child: Row(
                children: [
                  AppIcon(name: a.name),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          a.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          formatMinutes(a.minutes),
                          style: AppTypography.caption.copyWith(fontSize: 12.5),
                        ),
                        const SizedBox(height: 5),
                        _Bar(value: a.minutes / max),
                        const SizedBox(height: AppSpacing.md),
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
        minHeight: 6,
        borderRadius: AppRadii.pill,
        backgroundColor: AppColors.hairline,
        color: AppColors.chartSocial,
      ),
    );
  }
}

class _ProtectionCard extends StatelessWidget {
  const _ProtectionCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final ok = summary.protectionOk;
    final icon = ok
        ? CupertinoIcons.checkmark_shield_fill
        : CupertinoIcons.exclamationmark_shield_fill;
    final seen = summary.lastSeenMinutes;
    final battery = summary.batteryPercent;
    final details = [
      if (seen != null) 'Aloqa: ${formatAgo(seen)}',
      if (battery != null) 'Batareya $battery%',
    ].join(' · ');
    return BentoCard(
      onTap: () => showSoonSheet(
        context,
        icon: icon,
        tone: ok ? BadgeTone.green : BadgeTone.crimson,
        title: ok ? 'Himoya faol' : 'Himoya to‘liq emas',
        text:
            'Farzand telefonidagi ruxsatlar va qurilma holatini '
            'shu yerda tekshirasiz.',
      ),
      border: AppColors.white,
      gradient: LinearGradient(
        colors: ok
            ? const [Color(0xFFDDF5E6), Color(0xFFF1FBF5)]
            : const [AppColors.crimsonSoft, Color(0xFFFEF4F6)],
      ),
      child: Row(
        children: [
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (r) => (ok ? BadgeTone.green : BadgeTone.crimson)
                .gradient
                .createShader(r),
            child: Icon(icon, size: 48),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CardTitle(ok ? 'Himoya faol' : 'Himoya to‘liq emas'),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    details,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.slate,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(
            CupertinoIcons.chevron_right,
            size: 18,
            color: AppColors.muted,
          ),
        ],
      ),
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
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: _pagePadding(context),
        children: [
          _box(44, w: 150, r: 14),
          const SizedBox(height: AppSpacing.xl),
          _box(86, w: 260, r: 18),
          const SizedBox(height: AppSpacing.xl),
          _box(56),
          const SizedBox(height: AppSpacing.lg),
          _box(330),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(flex: 9, child: _box(240)),
              const SizedBox(width: AppSpacing.md),
              Expanded(flex: 11, child: _box(240)),
            ],
          ),
        ],
      ),
    );
  }
}
