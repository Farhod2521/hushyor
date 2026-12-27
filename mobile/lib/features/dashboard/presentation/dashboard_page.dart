// Ota-ona bosh sahifasi (HUSHYOR.md §13.7.8, §3.1.4).
//
// Tepada — umumiy javob: hammasi joyidami, bugun jami qancha vaqt. Pastda —
// vaqt so'rovlari va farzandlar, har birining holati va tezkor amallari.
// Farzand bosilsa, uning batafsil sahifasi (ChildDetailPage) ochiladi.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hushyor/core/guard/guard.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/category_bar.dart';
import 'package:hushyor/core/widgets/child_avatar.dart';
import 'package:hushyor/core/widgets/floating_nav_bar.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/home_top_bar.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/navy_header.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/segmented.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/features/alerts/alerts_api.dart';
import 'package:hushyor/features/alerts/alerts_page.dart';
import 'package:hushyor/features/apps/domain/app_rule.dart';
import 'package:hushyor/features/apps/presentation/apps_cubit.dart';
import 'package:hushyor/features/apps/presentation/apps_page.dart';
import 'package:hushyor/features/apps/presentation/apps_tab.dart';
import 'package:hushyor/features/apps/presentation/child_apps_page.dart';
import 'package:hushyor/features/children/presentation/add_child_flow.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/control_cards.dart';
import 'package:hushyor/features/location/domain/location.dart';
import 'package:hushyor/features/location/presentation/location_page.dart';
import 'package:hushyor/features/schedules/domain/schedule.dart';
import 'package:hushyor/features/schedules/presentation/schedules_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    required this.parentName,
    required this.onOpenSettings,
    super.key,
  });

  final String? parentName;
  final VoidCallback onOpenSettings;

  void _openChild(BuildContext context, ChildProfile c) {
    final cubit = context.read<DashboardCubit>();
    // Yangi sahifa ildiz navigatorda ochiladi: kerakli provider'lar uzatiladi.
    final appsRepo = context.read<AppsRepository>();
    final schedulesRepo = context.read<SchedulesRepository>();
    final locationRepo = context.read<LocationRepository>();
    unawaited(cubit.selectChild(c.id));
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MultiRepositoryProvider(
            providers: [
              RepositoryProvider.value(value: appsRepo),
              RepositoryProvider.value(value: schedulesRepo),
              RepositoryProvider.value(value: locationRepo),
            ],
            child: BlocProvider.value(
              value: cubit,
              child: ChildDetailPage(childId: c.id),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openAlerts(BuildContext context) async {
    final cubit = context.read<DashboardCubit>();
    final repo = context.read<AlertsRepository>();
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => AlertsPage(repo: repo)));
    // Qo'ng'iroqchadagi son yangilansin.
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final alerts = context.select<DashboardCubit, int>((c) {
      final s = c.state;
      return s is DashboardLoaded
          ? s.summaries.values.fold(0, (n, x) => n + x.newAlerts)
          : 0;
    });
    return RefreshIndicator(
      color: AppColors.brandBlue,
      backgroundColor: AppColors.white,
      edgeOffset: MediaQuery.viewPaddingOf(context).top,
      onRefresh: context.read<DashboardCubit>().load,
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
                  name: parentName,
                  greet: true,
                  onDark: true,
                  alerts: alerts,
                  onBell: () => _openAlerts(context),
                  onAvatar: onOpenSettings,
                ),
                const SizedBox(height: AppSpacing.lg),
                BlocBuilder<DashboardCubit, DashboardState>(
                  builder: (context, state) => state is DashboardLoaded
                      ? _FamilyToday(state: state)
                      : Text(
                          'Farzandlaringizning bugungi ekran vaqti'.tr,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.onNavySoft,
                          ),
                        ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const TimeRequestsSection(),
                const SizedBox(height: AppSpacing.md),
                BlocBuilder<DashboardCubit, DashboardState>(
                  builder: (context, state) => switch (state) {
                    DashboardLoading() => const Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: CupertinoActivityIndicator(radius: 13),
                    ),
                    DashboardError() => _InfoCard(
                      icon: CupertinoIcons.wifi_slash,
                      tone: BadgeTone.orange,
                      title: 'Ma’lumot yuklanmadi'.tr,
                      text:
                          'Internet aloqasini tekshirib, qayta urinib ko‘ring.'
                              .tr,
                      action: 'Qayta urinish'.tr,
                      onAction: context.read<DashboardCubit>().load,
                    ),
                    DashboardEmpty() => _InfoCard(
                      icon: CupertinoIcons.person_badge_plus_fill,
                      tone: BadgeTone.blue,
                      title: 'Farzandingizni qo‘shing'.tr,
                      text:
                          'Farzandingiz telefonidagi kodni kiriting — bugun '
                                  'qancha vaqt ishlatgani shu yerda ko‘rinadi.'
                              .tr,
                      action: 'Farzand qo‘shish'.tr,
                      onAction: () => startAddChild(context),
                    ),
                    DashboardLoaded() => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, c) in state.children.indexed) ...[
                          if (i > 0) const SizedBox(height: AppSpacing.md),
                          Reveal(
                            order: 5 + i,
                            child: _ChildCard(
                              profile: c,
                              index: i,
                              summary: state.summaries[c.id],
                              onTap: () => _openChild(context, c),
                              onLocation: () => _openLocation(context, c),
                            ),
                          ),
                        ],
                      ],
                    ),
                  },
                ),
                BlocBuilder<DashboardCubit, DashboardState>(
                  builder: (context, state) =>
                      state is DashboardLoaded &&
                          state.summaries.values.any(
                            (s) => s.screenTimeMinutes > 0,
                          )
                      ? Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xxl),
                          child: _TodayByCategory(state: state),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: AppSpacing.md),
                _AddChildRow(onAdd: () => startAddChild(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void _openLocation(BuildContext context, ChildProfile profile) {
  final repo = context.read<LocationRepository>();
  unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocationPage(
          childId: profile.id,
          childName: profile.name,
          avatar: profile.avatar,
          repo: repo,
        ),
      ),
    ),
  );
}

/// Farzandning hozirgi holati bitta so'zda; eng muhimi birinchi.
enum _Status { unknown, unpaired, locked, guardOff, over, near, ok, noLimit }

_Status _statusOf(ChildProfile c, DashboardSummary? s) {
  if (c.lastSeenMinutes == null) return _Status.unpaired;
  if (s == null) return _Status.unknown;
  if (!s.paired) return _Status.unpaired;
  if (!s.guardOn) return _Status.guardOff;
  if (isLocked(s.lockedUntil)) return _Status.locked;
  final limit = s.limitMinutes ?? 0;
  if (limit == 0) return _Status.noLimit;
  if (s.screenTimeMinutes >= limit) return _Status.over;
  return s.screenTimeMinutes >= limit * 0.8 ? _Status.near : _Status.ok;
}

/// Matni, matn rangi va foni.
(String, Color, Color) _statusLook(_Status s) => switch (s) {
  _Status.unknown => ('Yuklanmoqda…'.tr, AppColors.slate, AppColors.segment),
  _Status.unpaired => ('Ulanmagan'.tr, AppColors.slate, AppColors.segment),
  _Status.locked => (
    'Qulflangan'.tr,
    AppColors.brandBlue,
    AppColors.periwinkle,
  ),
  _Status.guardOff => (
    'Himoya o‘chiq'.tr,
    AppColors.crimson,
    AppColors.crimsonSoft,
  ),
  _Status.over => ('Limit tugadi'.tr, AppColors.crimson, AppColors.crimsonSoft),
  _Status.near => ('Oz qoldi'.tr, AppColors.warnText, AppColors.warnSoft),
  _Status.ok => ('Me’yorda'.tr, AppColors.mintText, AppColors.greenSoft),
  _Status.noLimit => ('Limitsiz'.tr, AppColors.slate, AppColors.segment),
};

/// Bosh sahifaning asosiy javobi: farzandlar joyidami, bugun jami qancha
/// vaqt o'tdi va kunning qaysi soatlarida.
class _FamilyToday extends StatelessWidget {
  const _FamilyToday({required this.state});

  final DashboardLoaded state;

  @override
  Widget build(BuildContext context) {
    final statuses = [
      for (final c in state.children) _statusOf(c, state.summaries[c.id]),
    ];
    final care = statuses
        .where((s) => s == _Status.guardOff || s == _Status.over)
        .length;
    final blind = statuses.any(
      (s) => s == _Status.unknown || s == _Status.unpaired,
    );
    final hours = <int, int>{};
    for (final s in state.summaries.values) {
      for (final h in s.hours) {
        hours[h.hour] = (hours[h.hour] ?? 0) + h.total;
      }
    }
    final total = hours.values.fold(0, (n, m) => n + m);
    final (icon, title, color) = care > 0
        ? (
            CupertinoIcons.exclamationmark_triangle,
            trf('{0} ta farzandga e’tibor kerak', [care]),
            const Color(0xFFFFC27A),
          )
        : blind
        ? (
            CupertinoIcons.info_circle,
            'Ma’lumot to‘liq emas'.tr,
            AppColors.onNavySoft,
          )
        : (
            CupertinoIcons.checkmark_shield,
            'Hammasi joyida'.tr,
            const Color(0xFF6FE3A5),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Bugun jami ekran vaqti'.tr,
          style: AppTypography.bodySmall.copyWith(color: AppColors.onNavySoft),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            formatMinutes(total),
            style: AppTypography.display.copyWith(
              color: AppColors.onBrand,
              fontSize: 44,
              height: 1.15,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        if (total > 0) ...[
          const SizedBox(height: AppSpacing.lg),
          HourBars(
            minutes: hours,
            height: 56,
            color: AppColors.onNavyBlue,
            labelColor: AppColors.onNavySoft,
            trackColor: AppColors.onBrand.withValues(alpha: 0.14),
          ),
        ],
      ],
    );
  }
}

/// Barcha farzandlar bo'yicha bugungi vaqt turlari.
class _TodayByCategory extends StatelessWidget {
  const _TodayByCategory({required this.state});

  final DashboardLoaded state;

  @override
  Widget build(BuildContext context) {
    int sum(int Function(DashboardSummary) f) =>
        state.summaries.values.fold(0, (n, s) => n + f(s));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Bugun nimaga ketdi'.tr,
          style: AppTypography.h3.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.md),
        BentoCard(
          child: CategoryShares(
            parts: usageCategories(
              social: sum((s) => s.socialMinutes),
              games: sum((s) => s.gamesMinutes),
              video: sum((s) => s.videoMinutes),
              other: sum((s) => s.otherMinutes),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddChildRow extends StatelessWidget {
  const _AddChildRow({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      onTap: onAdd,
      child: Row(
        children: [
          const IconBadge(icon: CupertinoIcons.person_badge_plus, size: 44),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Farzand qo‘shish'.tr,
                  style: AppTypography.body.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Telefonidagi 6 belgili kod bilan'.tr,
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
          Icon(CupertinoIcons.chevron_right, size: 16, color: AppColors.muted),
        ],
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag(this.status);

  final _Status status;

  @override
  Widget build(BuildContext context) {
    final (label, color, background) = _statusLook(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: background, borderRadius: AppRadii.pill),
      child: Text(
        label,
        maxLines: 1,
        style: AppTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Karta sarlavhasi va ixtiyoriy ">".
class _Header extends StatelessWidget {
  const _Header({required this.title, this.chevron = true});

  final String title;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.h3.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (chevron)
          Icon(CupertinoIcons.chevron_right, size: 16, color: AppColors.muted),
      ],
    );
  }
}

/// Farzand kartasi: holat, bugungi vaqt limitga nisbatan, eng ko'p
/// ishlatilgan ilovalar va ikki tezkor amal.
class _ChildCard extends StatelessWidget {
  const _ChildCard({
    required this.profile,
    required this.index,
    required this.summary,
    required this.onTap,
    required this.onLocation,
  });

  final ChildProfile profile;
  final int index;
  final DashboardSummary? summary;
  final VoidCallback onTap;
  final VoidCallback onLocation;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final paired = profile.lastSeenMinutes != null;
    final battery = s?.batteryPercent;
    return BentoCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ChildAvatar(
                avatar: profile.avatar,
                name: profile.name,
                size: 52,
                tone: PersonAvatar.toneAt(index),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: profile.isOnline
                                  ? AppColors.green
                                  : AppColors.chartOther,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            presenceLabel(profile),
                            style: AppTypography.caption,
                          ),
                          if (battery != null) ...[
                            const SizedBox(width: AppSpacing.sm),
                            Icon(
                              battery <= 20
                                  ? CupertinoIcons.battery_25_percent
                                  : CupertinoIcons.battery_75_percent,
                              size: 17,
                              color: battery <= 20
                                  ? AppColors.crimson
                                  : AppColors.muted,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '$battery%',
                              style: AppTypography.caption.copyWith(
                                color: battery <= 20 ? AppColors.crimson : null,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _StatusTag(_statusOf(profile, s)),
            ],
          ),
          if (!paired) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Telefonni ulash uchun bosing'.tr,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.brandBlue,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (s != null) ...[
            const SizedBox(height: AppSpacing.lg),
            _TimeAndLimit(summary: s),
            if (s.topApps.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  for (final a in s.topApps.take(3))
                    Expanded(
                      child: Row(
                        children: [
                          AppIcon(
                            name: a.name,
                            iconBase64: a.iconBase64,
                            size: 24,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              formatMinutes(a.minutes),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.slate,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: HButton(
                    label: 'Joylashuv'.tr,
                    icon: CupertinoIcons.location_solid,
                    variant: HButtonVariant.secondary,
                    compact: true,
                    onPressed: onLocation,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: HButton(
                    label: isLocked(s.lockedUntil)
                        ? 'Qulfni ochish'.tr
                        : 'Qulflash'.tr,
                    icon: isLocked(s.lockedUntil)
                        ? CupertinoIcons.lock_open_fill
                        : CupertinoIcons.lock_fill,
                    variant: HButtonVariant.secondary,
                    compact: true,
                    onPressed: () => toggleLock(
                      context,
                      childId: profile.id,
                      until: s.lockedUntil,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// "2 s 52 daq / 4 soat" va turlar chizig'i.
class _TimeAndLimit extends StatelessWidget {
  const _TimeAndLimit({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final used = s.screenTimeMinutes;
    final limit = (s.limitMinutes ?? 0) == 0 ? null : s.limitMinutes;
    final (text, color) = limit == null
        ? (null, AppColors.slate)
        : used >= limit
        ? (trf('{0} ortiq', [formatMinutes(used - limit)]), AppColors.crimson)
        : (trf('{0} qoldi', [formatMinutes(limit - used)]), AppColors.slate);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  TextSpan(
                    text: formatMinutes(used),
                    style: AppTypography.h2.copyWith(
                      fontSize: 26,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                    ),
                    children: [
                      if (limit != null)
                        TextSpan(
                          text: ' / ${formatLimit(limit)}',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.muted,
                            fontSize: 15,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (text != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Text(
                text,
                style: AppTypography.bodySmall.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        CategoryBar(
          parts: _parts(s),
          // Limit bo'lmasa, 8 soatga nisbatan.
          total: limit ?? 480,
        ),
      ],
    );
  }
}

List<(String, Color, int)> _parts(DashboardSummary s) => usageCategories(
  social: s.socialMinutes,
  games: s.gamesMinutes,
  video: s.videoMinutes,
  other: s.otherMinutes,
);

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.tone,
    required this.title,
    required this.text,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final BadgeTone tone;
  final String title;
  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          IconBadge(icon: icon, tone: tone, size: 56),
          const SizedBox(height: AppSpacing.md),
          Text(title, textAlign: TextAlign.center, style: AppTypography.h3),
          const SizedBox(height: AppSpacing.xs),
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.lg),
          HButton(label: action, onPressed: onAction),
        ],
      ),
    );
  }
}

/// Sahifa tepasidagi "<" va sarlavha.
/// Farzand sahifasi: profil, bugungi ekran vaqti, ko'rsatkichlar, ilovalar
/// va tezkor amallar.
class ChildDetailPage extends StatelessWidget {
  const ChildDetailPage({required this.childId, super.key});

  final String childId;

  /// Farzandning barcha ilovalari: bloklash va limitlar.
  void _openApps(BuildContext context) {
    final cubit = context.read<AppsCubit>();
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider.value(
            value: cubit,
            child: ChildAppsPage(childId: childId),
          ),
        ),
      ),
    );
  }

  void _openSchedules(BuildContext context) {
    final repo = context.read<SchedulesRepository>();
    final apps = context.read<AppsCubit>().state;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SchedulesPage(
            childId: childId,
            repo: repo,
            apps: apps is AppsLoaded ? apps.overview.apps : const [],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => AppsCubit(ctx.read<AppsRepository>())..load(childId),
      // Bosh sahifa ma'lumoti yangilanganda (har daqiqada) ilovalar ham.
      child: BlocListener<DashboardCubit, DashboardState>(
        listenWhen: (a, b) => b is DashboardLoaded && a != b,
        listener: (context, _) =>
            unawaited(context.read<AppsCubit>().load(childId)),
        child: Scaffold(
          body: SoftBackground(
            child: BlocBuilder<DashboardCubit, DashboardState>(
              builder: (context, state) {
                if (state is! DashboardLoaded) {
                  return const Center(child: CupertinoActivityIndicator());
                }
                final profile = state.children
                    .where((c) => c.id == childId)
                    .firstOrNull;
                if (profile == null) {
                  // Farzand o'chirilgan (telefoni uzilgan): sahifa yopiladi.
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (context.mounted && Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }
                  });
                  return const Center(child: CupertinoActivityIndicator());
                }
                final index = state.children.indexOf(profile);
                final s = state.summaries[childId];
                return RefreshIndicator(
                  color: AppColors.brandBlue,
                  backgroundColor: AppColors.white,
                  onRefresh: context.read<DashboardCubit>().load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: EdgeInsets.only(
                      bottom:
                          MediaQuery.viewPaddingOf(context).bottom +
                          AppSpacing.xl,
                    ),
                    children: [
                      NavyHeader(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _DetailTopBar(
                              title: 'Farzandim'.tr,
                              onMenu: () => _showMenu(context, profile),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            PersonToday(
                              profile: profile,
                              index: index,
                              summary: s,
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (s == null)
                              const Padding(
                                padding: EdgeInsets.all(AppSpacing.xl),
                                child: CupertinoActivityIndicator(),
                              )
                            else if (!s.paired)
                              Reveal(
                                order: 1,
                                child: _NotPaired(
                                  childId: childId,
                                  name: profile.name,
                                ),
                              )
                            else ...[
                              Reveal(
                                child: _ChildActions(
                                  locked: isLocked(s.lockedUntil),
                                  onOpenApps: () => _openApps(context),
                                  onOpenSchedules: () =>
                                      _openSchedules(context),
                                  onOpenLocation: () =>
                                      _openLocation(context, profile),
                                  onLock: () => toggleLock(
                                    context,
                                    childId: childId,
                                    until: s.lockedUntil,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TimeRequestsSection(childId: childId),
                              if (!s.guardOn) ...[
                                const Reveal(order: 1, child: _GuardOffCard()),
                                const SizedBox(height: AppSpacing.md),
                              ],
                              if (isLocked(s.lockedUntil)) ...[
                                BentoCard(
                                  child: LockSection(
                                    childId: childId,
                                    until: s.lockedUntil,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],
                              Reveal(
                                order: 1,
                                child: _ScreenTimeHero(summary: s),
                              ),
                              const SizedBox(height: AppSpacing.xxl),
                              Reveal(
                                order: 4,
                                child: _ChildSections(
                                  childId: childId,
                                  apps: s.topApps,
                                  onOpenApps: () => _openApps(context),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  void _showMenu(BuildContext context, ChildProfile profile) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (sheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(CupertinoIcons.device_phone_portrait),
                  title: Text('Ulangan qurilmalar'.tr),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    unawaited(
                      openChildDevices(
                        context,
                        childId: profile.id,
                        childName: profile.name,
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(CupertinoIcons.link),
                  title: Text('Yana telefon ulash'.tr),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    unawaited(
                      startPairing(
                        context,
                        childId: profile.id,
                        childName: profile.name,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailTopBar extends StatelessWidget {
  const _DetailTopBar({required this.title, required this.onMenu});

  final String title;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Pressable(
          onTap: () => Navigator.of(context).maybePop(),
          scale: 0.9,
          semanticLabel: 'Orqaga'.tr,
          child: const SizedBox.square(
            dimension: 44,
            child: Icon(
              CupertinoIcons.arrow_left,
              size: 24,
              color: AppColors.onBrand,
            ),
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.h3.copyWith(
              color: AppColors.onBrand,
              fontSize: 18,
            ),
          ),
        ),
        Pressable(
          onTap: onMenu,
          scale: 0.9,
          semanticLabel: 'Boshqa amallar'.tr,
          child: const SizedBox.square(
            dimension: 44,
            child: Icon(
              CupertinoIcons.ellipsis,
              size: 24,
              color: AppColors.onBrand,
            ),
          ),
        ),
      ],
    );
  }
}

/// To'q panel ichida: kim, telefoni qanday holatda va bugungi ekran vaqti.
class PersonToday extends StatelessWidget {
  const PersonToday({
    required this.profile,
    required this.summary,
    this.index = 0,
    super.key,
  });

  final ChildProfile profile;
  final int index;
  final DashboardSummary? summary;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final battery = s?.batteryPercent;
    final android = androidVersionName(s?.androidSdk);
    final used = s?.screenTimeMinutes ?? 0;
    final limit = s?.limitMinutes ?? 0;
    final soft = AppTypography.caption.copyWith(color: AppColors.onNavySoft);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            // To'q fonda och nishon ko'rinmaydi: ostiga oq doira.
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.paper,
                shape: BoxShape.circle,
              ),
              child: ChildAvatar(
                avatar: profile.avatar,
                name: profile.name,
                size: 56,
                tone: PersonAvatar.toneAt(index),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.h3.copyWith(
                      color: AppColors.onBrand,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '● ',
                          style: TextStyle(
                            color: profile.isOnline
                                ? const Color(0xFF4ADE80)
                                : AppColors.onNavySoft,
                          ),
                        ),
                        TextSpan(
                          text: [
                            presenceLabel(profile),
                            if (battery != null) '$battery%',
                            ?android,
                          ].join('  ·  '),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: soft,
                  ),
                  if (s?.deviceModel case final m?)
                    Text(
                      m,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: soft,
                    ),
                ],
              ),
            ),
          ],
        ),
        if (s != null && s.paired) ...[
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bugungi ekran vaqti'.tr,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.onNavySoft,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatMinutes(used),
                        style: AppTypography.display.copyWith(
                          color: AppColors.onBrand,
                          fontSize: 42,
                          height: 1.15,
                        ),
                      ),
                    ),
                    Text(
                      limit == 0
                          ? 'Kunlik limit qo‘yilmagan'.tr
                          : used >= limit
                          ? trf('{0} ortiq', [formatMinutes(used - limit)])
                          : trf('{0} qoldi', [formatMinutes(limit - used)]),
                      style: AppTypography.bodySmall.copyWith(
                        color: limit > 0 && used >= limit
                            ? const Color(0xFFFF9DB0)
                            : AppColors.onNavySoft,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (limit > 0) ...[
                const SizedBox(width: AppSpacing.md),
                UsageRing(
                  value: used / limit,
                  color: used >= limit
                      ? const Color(0xFFFF5C7C)
                      : used >= limit * 0.8
                      ? AppColors.chartVideo
                      : AppColors.onNavyBlue,
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// Bugun batafsil: soatlar, turlar va qisqa ko'rsatkichlar.
class _ScreenTimeHero extends StatelessWidget {
  const _ScreenTimeHero({required this.summary, this.byCategory = true});

  final DashboardSummary summary;

  /// Farzand telefonining o'zida soatlar va ilova turlari ma'lum emas.
  final bool byCategory;

  @override
  Widget build(BuildContext context) {
    final used = summary.screenTimeMinutes > 0;
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  byCategory && used
                      ? 'Soatlar bo‘yicha'.tr
                      : 'Bugun qisqacha'.tr,
                  style: AppTypography.h3.copyWith(fontSize: 17),
                ),
              ),
              if (summary.changePercent case final change?)
                ChangeChip(percent: change),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (byCategory && used) ...[
            HourBars(minutes: {for (final h in summary.hours) h.hour: h.total}),
            const SizedBox(height: AppSpacing.lg),
            CategoryShares(parts: _parts(summary)),
            const SizedBox(height: AppSpacing.lg),
            Divider(height: 1, color: AppColors.hairline),
            const SizedBox(height: AppSpacing.md),
          ],
          _StatsRow(summary: summary),
        ],
      ),
    );
  }
}

/// Ochilishlar soni va birinchi foydalanish vaqti.
class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final first = summary.firstUseHour;
    return Row(
      children: [
        for (final (i, (icon, value, label)) in [
          (
            CupertinoIcons.square_grid_2x2,
            trf('{0} marta', [summary.launches]),
            'Ilova ochilgan'.tr,
          ),
          (
            CupertinoIcons.sunrise,
            first == null ? '—' : '${first.toString().padLeft(2, '0')}:00',
            'Birinchi foydalanish'.tr,
          ),
        ].indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Row(
              children: [
                Icon(icon, size: 22, color: AppColors.brandBlue),
                const SizedBox(width: AppSpacing.sm + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        label,
                        maxLines: 2,
                        style: AppTypography.caption.copyWith(height: 1.25),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Farzand sahifasidagi bo'limlar: Ilovalar · Telegram · Saytlar. Tanlangan
/// bo'lim ma'lumoti kartalar ostida ochiladi (sukut bo'yicha — Ilovalar).
class _ChildSections extends StatefulWidget {
  const _ChildSections({
    required this.childId,
    required this.apps,
    required this.onOpenApps,
  });

  final String childId;
  final List<AppUsage> apps;
  final VoidCallback onOpenApps;

  @override
  State<_ChildSections> createState() => _ChildSectionsState();
}

class _ChildSectionsState extends State<_ChildSections> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HSegmented<int>(
          items: [(0, 'Ilovalar'.tr), const (1, 'Telegram'), (2, 'Saytlar'.tr)],
          selected: _tab,
          onSelected: (i) => setState(() => _tab = i),
        ),
        const SizedBox(height: AppSpacing.md),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(
            key: ValueKey(_tab),
            child: switch (_tab) {
              0 => _TodayAppsCard(
                childId: widget.childId,
                apps: widget.apps,
                onTap: widget.onOpenApps,
              ),
              1 => _UsageGroupCard(
                childId: widget.childId,
                fallback: widget.apps,
                title: 'Telegram bugun'.tr,
                packages: _telegramPackages,
                nameHint: 'telegram',
                empty: 'Bugun Telegram ishlatilmagan'.tr,
                note:
                    'Faqat vaqt hisoblanadi — chat va xabarlar o‘qilmaydi.'.tr,
              ),
              _ => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SitesCard(childId: widget.childId),
                  const SizedBox(height: AppSpacing.md),
                  _UsageGroupCard(
                    childId: widget.childId,
                    fallback: widget.apps,
                    title: 'Brauzerlar bugun'.tr,
                    packages: _browserPackages,
                    nameHint: 'browser',
                    empty: 'Bugun brauzer ishlatilmagan'.tr,
                    note:
                        'Faqat sayt nomi ko‘rinadi — sahifa matni va '
                                'xabarlar o‘qilmaydi.'
                            .tr,
                  ),
                ],
              ),
            },
          ),
        ),
      ],
    );
  }
}

/// "Sayt hisobot": farzand bugun brauzerda ochgan saytlar (faqat domen),
/// har biri necha marta ochilgani, qancha vaqt va oxirgi marta qachon.
class _SitesCard extends StatefulWidget {
  const _SitesCard({required this.childId});

  final String childId;

  @override
  State<_SitesCard> createState() => _SitesCardState();
}

class _SitesCardState extends State<_SitesCard> {
  static const _collapsed = 6;

  List<SiteVisit>? _sites;
  bool _failed = false;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final sites = await context.read<AppsRepository>().sites(widget.childId);
      if (mounted) {
        setState(() {
          _sites = sites;
          _failed = false;
        });
      }
    } on Exception {
      if (mounted) setState(() => _failed = true);
    }
  }

  static String _time(DateTime? t) => t == null
      ? ''
      : '${t.hour.toString().padLeft(2, '0')}:'
            '${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final sites = _sites;
    final all = sites ?? <SiteVisit>[];
    final collapsible = all.length > _collapsed;
    final visible = collapsible && !_expanded
        ? all.take(_collapsed).toList()
        : all;
    // Bosh sahifa har daqiqada yangilanganda saytlar ham yangilanadi.
    return BlocListener<DashboardCubit, DashboardState>(
      listenWhen: (a, b) => b is DashboardLoaded && a != b,
      listener: (_, _) => unawaited(_load()),
      child: BentoCard(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md + 2,
          AppSpacing.md + 2,
          AppSpacing.md,
          AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              title: sites == null || sites.isEmpty
                  ? 'Bugun ochilgan saytlar'.tr
                  : trf('Bugun ochilgan saytlar · {0} ta', [sites.length]),
              chevron: false,
            ),
            const SizedBox(height: AppSpacing.xs),
            if (sites == null && !_failed)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: CupertinoActivityIndicator(),
              )
            else if (all.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(
                  _failed
                      ? 'Saytlar ro‘yxati yuklanmadi'.tr
                      : 'Bugun hali sayt ochilmagan.\nFarzand telefonida '
                                '“Hushyor himoyasi” yoqilgan bo‘lishi kerak.'
                            .tr,
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(color: AppColors.slate),
                ),
              ),
            for (final (i, s) in visible.indexed) ...[
              if (i > 0)
                Divider(height: 1, indent: 48, color: AppColors.hairline),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    _DomainBadge(domain: s.domain),
                    const SizedBox(width: AppSpacing.sm + 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.domain,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            [
                              trf('{0} marta', [s.visits]),
                              if (s.seconds >= 60)
                                formatMinutes(s.seconds ~/ 60),
                              ?s.browserLabel,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      _time(s.lastAt),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (collapsible) ...[
              Divider(height: 1, color: AppColors.hairline),
              Pressable(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          _expanded
                              ? 'Kamroq ko‘rsatish'.tr
                              : trf('Barchasini ko‘rish ({0})', [all.length]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.brandBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          CupertinoIcons.chevron_down,
                          size: 16,
                          color: AppColors.brandBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else
              const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

/// Sayt belgisi: domenning bosh harfi, rangi domendan.
class _DomainBadge extends StatelessWidget {
  const _DomainBadge({required this.domain});

  final String domain;

  static const _colors = [
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFF0EA5E9),
    Color(0xFFF97316),
    Color(0xFF10B981),
    Color(0xFFEF4444),
    Color(0xFFEAB308),
  ];

  @override
  Widget build(BuildContext context) {
    final color =
        _colors[domain.codeUnits.fold(0, (a, b) => a + b) % _colors.length];
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        domain.isEmpty ? '?' : domain[0].toUpperCase(),
        style: AppTypography.bodySmall.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

const _telegramPackages = {
  'org.telegram.messenger',
  'org.telegram.messenger.web',
  'org.telegram.plus',
  'org.thunderdog.challegram',
  'uz.unnarsx.cherrygram',
  'tw.nekomimi.nekogram',
  'com.exteragram.messenger',
};

const _browserPackages = {
  'com.android.chrome',
  'org.mozilla.firefox',
  'com.opera.browser',
  'com.opera.mini.native',
  'com.yandex.browser',
  'com.sec.android.app.sbrowser',
  'com.microsoft.emmx',
  'com.brave.browser',
  'com.mi.globalbrowser',
  'com.android.browser',
  'com.duckduckgo.mobile.android',
};

/// Bir guruh ilovalar (Telegram yoki brauzerlar) bugungi vaqti.
class _UsageGroupCard extends StatelessWidget {
  const _UsageGroupCard({
    required this.childId,
    required this.fallback,
    required this.title,
    required this.packages,
    required this.nameHint,
    required this.empty,
    required this.note,
  });

  final String childId;
  final List<AppUsage> fallback;
  final String title;
  final Set<String> packages;

  /// Paket ro'yxatida bo'lmasa, nomida shu so'z bo'lgan ilovalar ham olinadi.
  final String nameHint;
  final String empty;
  final String note;

  bool _matches(String package, String name) =>
      packages.contains(package) ||
      package.toLowerCase().contains(nameHint) ||
      name.toLowerCase().contains(nameHint);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppsCubit, AppsState>(
      builder: (context, state) {
        final loaded = state is AppsLoaded && state.childId == childId;
        final all = loaded
            ? state.overview.apps
            : [
                for (final a in fallback)
                  AppRule(
                    name: a.name,
                    packageName: a.packageName,
                    category: AppCategory.other,
                    minutes: a.minutes,
                    limitMinutes: a.ruleLimitMinutes,
                    blocked: a.ruleMode == 'blocked',
                    iconBase64: a.iconBase64,
                  ),
              ];
        final group = [
          for (final a in all)
            if (a.minutes > 0 && _matches(a.packageName, a.name)) a,
        ]..sort((x, y) => y.minutes.compareTo(x.minutes));
        final total = group.fold(0, (n, a) => n + a.minutes);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppsListCard(
              title: group.isEmpty
                  ? title
                  : '$title · ${formatMinutesLong(total)}',
              apps: group,
              mode: loaded ? AppRowMode.manage : AppRowMode.waiting,
              emptyText: empty,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  CupertinoIcons.lock_shield,
                  size: 15,
                  color: AppColors.slate,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    note,
                    style: AppTypography.caption.copyWith(
                      fontSize: 13,
                      color: AppColors.slate,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// "Ilovalar bugun" (ota-ona uchun): ilovalar ro'yxati kelgach ruxsat/blok
/// tugmalari ishlaydi; ungacha bugungi top ilovalar ko'rinadi.
class _TodayAppsCard extends StatelessWidget {
  const _TodayAppsCard({
    required this.childId,
    required this.apps,
    required this.onTap,
  });

  final String childId;

  /// Ilovalar ro'yxati kelguncha ko'rsatiladigan bugungi top ilovalar.
  final List<AppUsage> apps;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppsCubit, AppsState>(
      builder: (context, state) {
        final loaded = state is AppsLoaded && state.childId == childId;
        final all = loaded
            ? ([
                for (final a in state.overview.apps)
                  if (a.minutes > 0) a,
              ]..sort((x, y) => y.minutes.compareTo(x.minutes)))
            : [
                for (final a in apps)
                  AppRule(
                    name: a.name,
                    packageName: a.packageName,
                    category: AppCategory.other,
                    minutes: a.minutes,
                    limitMinutes: a.ruleLimitMinutes,
                    blocked: a.ruleMode == 'blocked',
                    iconBase64: a.iconBase64,
                  ),
              ];
        return AppsListCard(
          title: 'Ilovalar bugun'.tr,
          apps: all,
          mode: loaded ? AppRowMode.manage : AppRowMode.waiting,
          onHeaderTap: onTap,
        );
      },
    );
  }
}

enum AppRowMode {
  /// Ota-ona: holatni almashtiradi, ⋮ menyusi bor.
  manage,

  /// Ota-ona, ro'yxat hali yuklanmagan: tugmalar vaqtincha o'chiq.
  waiting,

  /// Farzand telefoni: faqat ko'radi.
  view,
}

/// Ilovalar kartasi: belgi, nom, vaqt, chiziq va ruxsat/blok holati.
/// [collapsedCount] berilsa, avval shuncha ilova ko'rinadi, pastdagi
/// strelka bilan qolgani ochiladi.
class AppsListCard extends StatefulWidget {
  const AppsListCard({
    required this.title,
    required this.apps,
    required this.mode,
    this.onHeaderTap,
    this.collapsedCount = 4,
    this.emptyText,
    super.key,
  });

  final String title;
  final List<AppRule> apps;
  final AppRowMode mode;
  final VoidCallback? onHeaderTap;
  final int? collapsedCount;

  /// null — "Bugun hali ilova ishlatilmagan".
  final String? emptyText;

  @override
  State<AppsListCard> createState() => _AppsListCardState();
}

class _AppsListCardState extends State<AppsListCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final all = widget.apps;
    final limit = widget.collapsedCount;
    final collapsible = limit != null && all.length > limit;
    final visible = collapsible && !_expanded ? all.take(limit).toList() : all;
    final max = all.isEmpty ? 1 : all.map((a) => a.minutes).reduce(math.max);
    final header = Padding(
      padding: const EdgeInsets.only(right: AppSpacing.md),
      child: _Header(title: widget.title, chevron: widget.onHeaderTap != null),
    );
    return BentoCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md + 2,
        AppSpacing.md + 2,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.onHeaderTap case final onTap?)
            Pressable(
              onTap: onTap,
              semanticLabel: 'Barcha ilovalar'.tr,
              child: header,
            )
          else
            header,
          const SizedBox(height: AppSpacing.xs),
          if (all.isEmpty)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.lg,
                bottom: AppSpacing.lg,
                right: AppSpacing.md,
              ),
              child: Text(
                widget.emptyText ?? 'Bugun hali ilova ishlatilmagan'.tr,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(color: AppColors.slate),
              ),
            ),
          for (final (i, a) in visible.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 46,
                endIndent: AppSpacing.md,
                color: AppColors.hairline,
              ),
            _TodayAppRow(app: a, max: max, mode: widget.mode),
          ],
          if (collapsible) ...[
            Divider(
              height: 1,
              endIndent: AppSpacing.md,
              color: AppColors.hairline,
            ),
            Pressable(
              onTap: () => setState(() => _expanded = !_expanded),
              semanticLabel: _expanded ? 'Yig‘ish'.tr : 'Barchasini ko‘rish'.tr,
              child: Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.sm + 2,
                  bottom: AppSpacing.sm,
                  right: AppSpacing.md,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        _expanded
                            ? 'Kamroq ko‘rsatish'.tr
                            : trf('Barchasini ko‘rish ({0})', [all.length]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.brandBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        CupertinoIcons.chevron_down,
                        size: 16,
                        color: AppColors.brandBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else
            const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _TodayAppRow extends StatelessWidget {
  const _TodayAppRow({
    required this.app,
    required this.max,
    required this.mode,
  });

  final AppRule app;
  final int max;
  final AppRowMode mode;

  @override
  Widget build(BuildContext context) {
    final limit = app.limitMinutes;
    final manage = mode == AppRowMode.manage;
    final used = app.minutes == 0
        ? 'Bugun ochilmagan'.tr
        : formatMinutesLong(app.minutes);
    return Padding(
      padding: EdgeInsets.only(
        top: 10,
        bottom: 10,
        right: mode == AppRowMode.view ? AppSpacing.md : 0,
      ),
      child: Row(
        children: [
          AppIcon(name: app.name, iconBase64: app.iconBase64, size: 40),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  app.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  [
                    if (limit == null)
                      used
                    else
                      '${formatMinutes(app.minutes)} / ${formatLimit(limit)}',
                    if (app.blocked) 'Bloklangan'.tr,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: app.blocked ? AppColors.crimson : null,
                  ),
                ),
                const SizedBox(height: 5),
                ProgressLine(
                  value: max == 0 ? 0 : app.minutes / max,
                  height: 5,
                  color: app.blocked ? AppColors.crimson : AppColors.brandBlue,
                ),
              ],
            ),
          ),
          if (mode != AppRowMode.view) ...[
            const SizedBox(width: AppSpacing.sm),
            AppAccessSwitch(
              app: app,
              onChanged: manage ? () => toggleAppBlocked(context, app) : null,
            ),
          ],
          if (mode != AppRowMode.view)
            Pressable(
              onTap: manage ? () => showAppActions(context, app) : null,
              semanticLabel: trf('{0} amallari', [app.name]),
              child: const SizedBox(
                width: 32,
                height: 44,
                child: Icon(CupertinoIcons.ellipsis_vertical, size: 19),
              ),
            ),
        ],
      ),
    );
  }
}

DashboardSummary _ownSummary(TodaySummary today) {
  final minutes = today.totalSeconds ~/ 60;
  return DashboardSummary(
    hours: [HourUsage(hour: 0, other: minutes)],
    limitMinutes: null,
    topApps: const [],
    newAlerts: 0,
    protectionOk: true,
    changePercent: today.changePercent,
    batteryPercent: today.battery,
    deviceName: today.manufacturer,
    deviceModel: deviceModelLabel(today.manufacturer, today.model),
    androidSdk: today.sdk,
    launches: today.launches,
    firstUseHour: today.firstUseHour,
  );
}

/// Farzand telefonining o'zida, to'q panel ichida.
class OwnPhoneHeader extends StatelessWidget {
  const OwnPhoneHeader({
    required this.name,
    required this.avatar,
    required this.today,
    required this.lastSyncAt,
    super.key,
  });

  final String name;
  final String? avatar;
  final TodaySummary today;
  final DateTime? lastSyncAt;

  @override
  Widget build(BuildContext context) {
    final sync = lastSyncAt;
    final profile = ChildProfile(
      id: 'me',
      name: name,
      avatar: avatar ?? '',
      lastSeenMinutes: sync == null
          ? 0
          : DateTime.now().difference(sync).inMinutes.clamp(0, 1 << 20),
    );
    return PersonToday(profile: profile, summary: _ownSummary(today));
  }
}

/// Farzand telefonining o'zida ko'rinadigan bosh qism: ota-ona ko'radigan
/// farzand sahifasi bilan bir xil — profil, ekran vaqti, ko'rsatkichlar va
/// bugungi ilovalar (ma'lumot telefonning o'zidan).
class OwnPhoneOverview extends StatelessWidget {
  const OwnPhoneOverview({required this.today, this.onOpenApps, super.key});

  final TodaySummary today;
  final VoidCallback? onOpenApps;

  @override
  Widget build(BuildContext context) {
    final summary = _ownSummary(today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(
          order: 1,
          child: _ScreenTimeHero(summary: summary, byCategory: false),
        ),
        const SizedBox(height: AppSpacing.md),
        Reveal(
          order: 3,
          child: AppsListCard(
            title: 'Ilovalar bugun'.tr,
            apps: [
              for (final a in today.apps)
                if (a.seconds >= 60) appRuleFromToday(a),
            ],
            mode: AppRowMode.view,
            onHeaderTap: onOpenApps,
          ),
        ),
      ],
    );
  }
}

/// Telefondagi ilova (native) → ro'yxat qatori.
AppRule appRuleFromToday(TodayApp a) => AppRule(
  name: a.label,
  packageName: a.packageName,
  category: AppCategory.other,
  minutes: a.seconds ~/ 60,
  limitMinutes: a.ruleMode == 'limited' ? a.ruleLimitMinutes : null,
  blocked: a.ruleMode == 'blocked',
  iconBase64: a.iconBase64,
);

/// "Xiaomi 23090RA98G": model ishlab chiqaruvchi bilan boshlansa,
/// takrorlanmaydi.
String? deviceModelLabel(String? manufacturer, String? model) {
  final maker = (manufacturer ?? '').trim();
  final m = (model ?? '').trim();
  if (maker.isEmpty) return m.isEmpty ? null : m;
  final name = maker[0].toUpperCase() + maker.substring(1);
  if (m.isEmpty) return name;
  if (m.toLowerCase().startsWith(maker.toLowerCase())) return m;
  return '$name $m';
}

/// Farzand telefonida "Hushyor himoyasi" o'chiq: bloklash va saytlar
/// ishlamaydi — ota-onaga nima qilish kerakligi aytiladi.
class _GuardOffCard extends StatelessWidget {
  const _GuardOffCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.crimsonSoft,
        borderRadius: BentoCard.radius,
        border: Border.all(color: AppColors.crimson.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            CupertinoIcons.exclamationmark_shield_fill,
            color: AppColors.crimson,
            size: 26,
          ),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Telefonda “Hushyor himoyasi” o‘chiq'.tr,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.crimson,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Ilovalarni bloklash va sayt hisobot ishlamaydi. '
                          'Farzand telefonida Hushyor’ni oching va '
                          '“Yoqish” tugmasini bosing.'
                      .tr,
                  style: AppTypography.caption.copyWith(
                    fontSize: 13,
                    height: 1.35,
                    color: AppColors.ink,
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

/// Tezkor amallar: blok va limit, kun tartibi, joylashuv.
class _ChildActions extends StatelessWidget {
  const _ChildActions({
    required this.locked,
    required this.onLock,
    required this.onOpenApps,
    required this.onOpenSchedules,
    required this.onOpenLocation,
  });

  final bool locked;
  final VoidCallback onLock;
  final VoidCallback onOpenApps;
  final VoidCallback onOpenSchedules;
  final VoidCallback onOpenLocation;

  @override
  Widget build(BuildContext context) {
    final items = [
      (CupertinoIcons.hourglass, BadgeTone.blue, 'Limitlar'.tr, onOpenApps),
      (
        CupertinoIcons.calendar,
        BadgeTone.blue,
        'Kun tartibi'.tr,
        onOpenSchedules,
      ),
      (
        CupertinoIcons.location_solid,
        BadgeTone.blue,
        'Joylashuv'.tr,
        onOpenLocation,
      ),
      (
        locked ? CupertinoIcons.lock_open : CupertinoIcons.lock,
        locked ? BadgeTone.crimson : BadgeTone.blue,
        locked ? 'Qulfni ochish'.tr : 'Qulflash'.tr,
        onLock,
      ),
    ];
    return Row(
      children: [
        for (final (i, (icon, tone, label, onTap)) in items.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: BentoCard(
              onTap: onTap,
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.md,
                horizontal: AppSpacing.xs,
              ),
              child: Column(
                children: [
                  IconBadge(icon: icon, tone: tone, size: 42),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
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
            trf('{0} telefoni hali ulanmagan', [name]),
            textAlign: TextAlign.center,
            style: AppTypography.h3,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Farzand telefonida Hushyor ilovasini oching: Sozlamalar → '
                    '“Bu telefon” bo‘limidagi 6 belgili kodni shu yerga '
                    'kiriting. Shundan keyin ilovalar va ekran vaqti ko‘rinadi.'
                .tr,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.xl),
          HButton(
            label: 'Kodni kiritish'.tr,
            icon: CupertinoIcons.link,
            onPressed: () =>
                startPairing(context, childId: childId, childName: name),
          ),
        ],
      ),
    );
  }
}
