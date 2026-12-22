// "Ilovalar" tabi: bugungi umumiy vaqt, holat filtri, qidiruv,
// kategoriyalar va ilovalar ro'yxati (bloklash / ruxsat berish).
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
import 'package:hushyor/features/apps/presentation/widgets/mini_bars.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';

enum _Status { all, allowed, blocked }

/// Kategoriya chip'i: null — barchasi.
const _categories = <(AppCategory?, String, IconData)>[
  (null, 'Barchasi', CupertinoIcons.square_grid_2x2),
  (AppCategory.social, 'Ijtimoiy', CupertinoIcons.person_2),
  (AppCategory.games, 'O‘yinlar', CupertinoIcons.game_controller),
  (AppCategory.video, 'Video', CupertinoIcons.play_circle),
  (AppCategory.education, 'Ta’lim', CupertinoIcons.book),
  (AppCategory.other, 'Boshqa', CupertinoIcons.ellipsis_circle),
];

class AppsTab extends StatefulWidget {
  const AppsTab({required this.dashboard, super.key});

  final DashboardLoaded dashboard;

  @override
  State<AppsTab> createState() => _AppsTabState();
}

class _AppsTabState extends State<AppsTab> {
  static const _collapsedCount = 6;

  _Status _status = _Status.all;
  AppCategory? _category;
  String _query = '';
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.dashboard;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedOpacity(
          opacity: d.summaryLoading ? 0.4 : 1,
          duration: const Duration(milliseconds: 200),
          child: _TodayAppsCard(dashboard: d),
        ),
        const SizedBox(height: AppSpacing.lg),
        BlocBuilder<AppsCubit, AppsState>(
          builder: (context, s) => switch (s) {
            AppsLoading() => const Padding(
              padding: EdgeInsets.all(AppSpacing.huge),
              child: CupertinoActivityIndicator(),
            ),
            AppsError() => _Retry(
              onRetry: () => context.read<AppsCubit>().load(d.selectedId),
            ),
            AppsLoaded() => _list(context, s.overview.apps),
          },
        ),
      ],
    );
  }

  Widget _list(BuildContext context, List<AppRule> apps) {
    final allowed = apps.where((a) => !a.blocked).length;
    final q = _query.trim().toLowerCase();
    final filtered = [
      for (final a in apps)
        if ((_status == _Status.all ||
                (_status == _Status.blocked) == a.blocked) &&
            (_category == null || a.category == _category) &&
            (q.isEmpty || a.name.toLowerCase().contains(q)))
          a,
    ];
    final visible = _expanded || filtered.length <= _collapsedCount
        ? filtered
        : filtered.take(_collapsedCount).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final (i, (status, label, count)) in [
              (_Status.all, 'Barchasi', apps.length),
              (_Status.allowed, 'Ruxsat', allowed),
              (_Status.blocked, 'Bloklangan', apps.length - allowed),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: i == 2 ? 13 : 10,
                child: _StatusChip(
                  status: status,
                  label: '$label ($count)',
                  selected: _status == status,
                  onTap: () => setState(() {
                    _status = status;
                    _expanded = false;
                  }),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _SearchField(
                onChanged: (v) => setState(() {
                  _query = v;
                  _expanded = false;
                }),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Pressable(
              onTap: () => showSoonSheet(
                context,
                icon: CupertinoIcons.slider_horizontal_3,
                title: 'Saralash',
                text:
                    'Ilovalarni vaqt, limit yoki nomi bo‘yicha '
                    'saralaysiz.',
              ),
              semanticLabel: 'Saralash',
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: const Icon(CupertinoIcons.slider_horizontal_3, size: 21),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, i) {
              final (cat, label, icon) = _categories[i];
              return _CategoryChip(
                label: label,
                icon: icon,
                selected: _category == cat,
                onTap: () => setState(() {
                  _category = cat;
                  _expanded = false;
                }),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxxl),
            child: Text(
              apps.isEmpty
                  ? 'Ilovalar ro‘yxati hali kelmadi.\n'
                        'Farzand telefoni ulangach, bir necha daqiqada '
                        'shu yerda ko‘rinadi.'
                  : 'Hech narsa topilmadi',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
            ),
          ),
        for (final a in visible)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _AppRow(app: a),
          ),
        if (filtered.length > _collapsedCount)
          Pressable(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _expanded
                        ? 'Kamroq ko‘rsatish'
                        : 'Barchasini ko‘rish (${filtered.length})',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.brandBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    _expanded
                        ? CupertinoIcons.chevron_up
                        : CupertinoIcons.chevron_down,
                    size: 16,
                    color: AppColors.brandBlue,
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: HButton(
                label: 'Ilova qo‘shish',
                icon: CupertinoIcons.add,
                onPressed: () => showSoonSheet(
                  context,
                  icon: CupertinoIcons.add,
                  title: 'Ilova qo‘shish',
                  text:
                      'Farzand telefoniga o‘rnatilmagan ilovaga ham '
                      'oldindan qoida qo‘yasiz.',
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: HButton(
                label: 'Guruhlab',
                icon: CupertinoIcons.square_grid_2x2,
                variant: HButtonVariant.secondary,
                onPressed: () => showSoonSheet(
                  context,
                  icon: CupertinoIcons.square_grid_2x2_fill,
                  tone: BadgeTone.violet,
                  title: 'Guruhlab boshqarish',
                  text:
                      'Bir nechta ilovaga, masalan barcha o‘yinlarga, '
                      'bitta umumiy limit qo‘yasiz.',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TodayAppsCard extends StatelessWidget {
  const _TodayAppsCard({required this.dashboard});

  final DashboardLoaded dashboard;

  @override
  Widget build(BuildContext context) {
    final s = dashboard.summary;
    final screen = s.screenTimeMinutes;
    final limit = s.limitMinutes;
    final ratio = limit == null || limit == 0 ? null : screen / limit;
    final change = s.changePercent;
    final over = (ratio ?? 0) > 1;
    return BentoCard(
      border: AppColors.white,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.white, AppColors.mist],
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(CupertinoIcons.square_stack_3d_up, size: 19),
              const SizedBox(width: 6),
              Text(
                'Bugungi ilovalar',
                style: AppTypography.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (change != null && change != 0) ChangeChip(percent: change),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatMinutes(screen),
            style: AppTypography.display.copyWith(
              fontSize: 40,
              height: 1.15,
              letterSpacing: -1.4,
            ),
          ),
          if (limit != null && ratio != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text.rich(
              TextSpan(
                style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
                children: [
                  TextSpan(
                    text: limit % 60 == 0
                        ? '${limit ~/ 60} soatlik limitning '
                        : 'Kunlik limitning ',
                  ),
                  TextSpan(
                    text: '${(ratio * 100).round()}%',
                    style: TextStyle(
                      color: over ? AppColors.coral : AppColors.brandBlue,
                      fontWeight: FontWeight.w800,
                      fontSize: 19,
                    ),
                  ),
                  const TextSpan(text: 'i'),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: ProgressLine(value: ratio, over: over),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  '${formatMinutes(screen)} / ${formatMinutes(limit)}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          MiniBars(
            hours: s.hours,
            height: 46,
            color: AppColors.chartSocial.withValues(alpha: 0.22),
            peakColor: AppColors.chartSocial,
            labelColor: AppColors.muted,
          ),
        ],
      ),
    );
  }
}

/// "↓ −18% kechagiga nisbatan".
class ChangeChip extends StatelessWidget {
  const ChangeChip({required this.percent, this.onDark = false, super.key});

  final int percent;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final less = percent < 0;
    final fg = less ? AppColors.mintText : AppColors.coral;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: onDark
            ? AppColors.white.withValues(alpha: 0.92)
            : (less ? AppColors.greenSoft : AppColors.coralSoft),
        borderRadius: AppRadii.pill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            less ? CupertinoIcons.arrow_down : CupertinoIcons.arrow_up,
            size: 12,
            color: fg,
          ),
          const SizedBox(width: 3),
          Text(
            '${less ? '−' : '+'}${percent.abs()}% kechagiga nisbatan',
            style: AppTypography.caption.copyWith(
              fontSize: 11.5,
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class ProgressLine extends StatelessWidget {
  const ProgressLine({
    required this.value,
    this.over = false,
    this.height = 8,
    this.color = AppColors.chartSocial,
    this.track = AppColors.hairline,
    super.key,
  });

  final double value;
  final bool over;
  final double height;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => LinearProgressIndicator(
        value: v,
        minHeight: height,
        borderRadius: AppRadii.pill,
        backgroundColor: track,
        color: over ? AppColors.coral : color,
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.status,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final _Status status;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, iconColor) = switch (status) {
      _Status.all => (CupertinoIcons.square_grid_2x2, AppColors.brandBlue),
      _Status.allowed => (
        CupertinoIcons.checkmark_circle_fill,
        AppColors.green,
      ),
      _Status.blocked => (CupertinoIcons.nosign, AppColors.crimson),
    };
    return Pressable(
      onTap: onTap,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.brandBlue, AppColors.brandBlueDeep],
                )
              : null,
          color: selected ? null : AppColors.white,
          borderRadius: AppRadii.pill,
          border: selected ? null : Border.all(color: AppColors.hairline),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? AppColors.white : iconColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 14,
                  color: selected ? AppColors.white : AppColors.ink,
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

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: AppRadii.pill,
      borderSide: BorderSide(color: AppColors.hairline),
    );
    return SizedBox(
      height: 48,
      child: TextField(
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: AppTypography.bodySmall,
        decoration: InputDecoration(
          hintText: 'Ilova nomini qidirish...',
          hintStyle: AppTypography.bodySmall.copyWith(color: AppColors.muted),
          prefixIcon: const Icon(
            CupertinoIcons.search,
            size: 20,
            color: AppColors.muted,
          ),
          filled: true,
          fillColor: AppColors.white,
          contentPadding: EdgeInsets.zero,
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: const BorderSide(color: AppColors.brandBlue),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.brandBlue : AppColors.ink;
    return Pressable(
      onTap: onTap,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.periwinkle : AppColors.white,
          borderRadius: AppRadii.pill,
          border: Border.all(
            color: selected ? AppColors.brandBlue : AppColors.hairline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: fg),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                fontSize: 13.5,
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppRow extends StatelessWidget {
  const _AppRow({required this.app});

  final AppRule app;

  @override
  Widget build(BuildContext context) {
    final limit = app.limitMinutes;
    final percent = (app.usage * 100).round();
    return BentoCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          AppIcon(name: app.name, size: 46, iconBase64: app.iconBase64),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${formatMinutes(app.minutes)} / '
                  '${limit == null ? 'Cheklovsiz' : formatLimit(limit)}',
                  style: AppTypography.caption.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ProgressLine(
                        value: app.usage,
                        height: 6,
                        over: app.usage >= 1,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    SizedBox(
                      width: 36,
                      child: Text(
                        '$percent%',
                        textAlign: TextAlign.right,
                        style: AppTypography.caption.copyWith(
                          fontSize: 12,
                          color: AppColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _StatusPill(blocked: app.blocked, onTap: () => _toggle(context, app)),
          Pressable(
            onTap: () => _more(context),
            semanticLabel: '${app.name} amallari',
            child: const SizedBox(
              width: 34,
              height: 44,
              child: Icon(CupertinoIcons.ellipsis_vertical, size: 19),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _more(BuildContext context) async {
    final action = await showOptionsSheet<String>(
      context,
      title: app.name,
      options: [
        SheetOption(
          value: 'toggle',
          label: app.blocked ? 'Ruxsat berish' : 'Bloklash',
          color: app.blocked ? AppColors.mintText : AppColors.crimson,
          leading: Icon(
            app.blocked
                ? CupertinoIcons.checkmark_circle
                : CupertinoIcons.nosign,
            color: app.blocked ? AppColors.green : AppColors.crimson,
          ),
        ),
        const SheetOption(
          value: 'limit',
          label: 'Kunlik limitni o‘zgartirish',
          leading: Icon(CupertinoIcons.timer, color: AppColors.brandBlue),
        ),
      ],
    );
    if (!context.mounted) return;
    switch (action) {
      case 'toggle':
        await _toggle(context, app);
      case 'limit':
        await showSoonSheet(
          context,
          icon: CupertinoIcons.timer,
          title: 'Kunlik limit',
          text:
              '${app.name} uchun kuniga qancha vaqt ruxsat berishni '
              'tanlaysiz.',
        );
    }
  }
}

Future<void> _toggle(BuildContext context, AppRule app) async {
  final messenger = ScaffoldMessenger.of(context);
  final ok = await context.read<AppsCubit>().setBlocked(
    app.packageName,
    blocked: !app.blocked,
  );
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          !ok
              ? 'O‘zgarishni saqlab bo‘lmadi'
              : app.blocked
              ? '${app.name} uchun ruxsat berildi'
              : '${app.name} bloklandi',
        ),
      ),
    );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.blocked, required this.onTap});

  final bool blocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = blocked ? AppColors.crimson : AppColors.mintText;
    return Pressable(
      onTap: onTap,
      semanticLabel: blocked ? 'Bloklangan' : 'Ruxsat etilgan',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 112,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          color: blocked ? AppColors.crimsonSoft : AppColors.greenSoft,
          borderRadius: AppRadii.pill,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                blocked
                    ? CupertinoIcons.nosign
                    : CupertinoIcons.checkmark_circle_fill,
                size: 16,
                color: blocked ? AppColors.crimson : AppColors.green,
              ),
              const SizedBox(width: 5),
              Text(
                blocked ? 'Bloklangan' : 'Ruxsat etilgan',
                style: AppTypography.caption.copyWith(
                  fontSize: 12.5,
                  color: color,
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

class _Retry extends StatelessWidget {
  const _Retry({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxxl),
      child: Column(
        children: [
          Text(
            'Ilovalar ro‘yxati yuklanmadi',
            style: AppTypography.bodySmall.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.md),
          HButton(
            label: 'Qayta urinish',
            variant: HButtonVariant.secondary,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
