// "Statistika" bo'limi (HUSHYOR.md §13.7): hafta va oy kesimida ekran vaqti.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/category_bar.dart';
import 'package:hushyor/core/widgets/child_avatar.dart';
import 'package:hushyor/core/widgets/floating_nav_bar.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/segmented.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';
import 'package:hushyor/features/stats/usage_report.dart';

class StatsTab extends StatefulWidget {
  const StatsTab({
    required this.loaderFor,
    this.children = const [],
    this.ownPhone = false,
    this.refreshKey = 0,
    super.key,
  });

  /// Farzand id'si bo'yicha yuklovchi; shu telefonning o'zi uchun id — ''.
  final UsageLoader Function(String childId) loaderFor;
  final List<ChildProfile> children;

  /// Farzand telefoni: Android faqat bir haftalik ma'lumot beradi.
  final bool ownPhone;

  /// O'zgarsa qayta yuklanadi.
  final int refreshKey;

  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> {
  int _days = 7;
  String? _childId;
  UsageReport? _report;
  bool _failed = false;

  /// Tanlangan kun ustuni.
  int? _selected;
  int _request = 0;

  String? get _id {
    if (widget.ownPhone) return '';
    if (widget.children.any((c) => c.id == _childId)) return _childId;
    return widget.children.firstOrNull?.id;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(StatsTab old) {
    super.didUpdateWidget(old);
    if (old.refreshKey != widget.refreshKey ||
        old.ownPhone != widget.ownPhone ||
        (_report == null && old.children != widget.children)) {
      unawaited(_load());
    }
  }

  Future<void> _load({bool clear = false}) async {
    final id = _id;
    final request = ++_request;
    if (clear) {
      setState(() {
        _report = null;
        _selected = null;
      });
    }
    if (id == null) return;
    try {
      final report = await widget.loaderFor(id)(_days);
      if (!mounted || request != _request) return;
      setState(() {
        _report = report;
        _failed = false;
      });
    } on Object {
      if (mounted && request == _request) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _report;
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.brandBlue,
      backgroundColor: AppColors.white,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          MediaQuery.viewPaddingOf(context).top + AppSpacing.lg,
          AppSpacing.lg,
          FloatingNavBar.clearance(context),
        ),
        children: [
          Text(
            'Statistika'.tr,
            style: AppTypography.h1.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (widget.children.length > 1 && !widget.ownPhone) ...[
            _ChildChips(
              children: widget.children,
              selected: _id,
              onSelected: (id) {
                _childId = id;
                unawaited(_load(clear: true));
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (!widget.ownPhone)
            HSegmented<int>(
              items: [
                (7, trf('{0} kun', [7])),
                (30, trf('{0} kun', [30])),
              ],
              selected: _days,
              onSelected: (d) {
                _days = d;
                unawaited(_load(clear: true));
              },
            ),
          const SizedBox(height: AppSpacing.lg),
          if (_id == null)
            _Empty('Farzand qo‘shilgach, statistika shu yerda ko‘rinadi'.tr)
          else if (r == null && _failed) ...[
            _Empty('Ma’lumot yuklanmadi'.tr),
            HButton(
              label: 'Qayta urinish'.tr,
              variant: HButtonVariant.secondary,
              onPressed: _load,
            ),
          ] else if (r == null)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.huge),
              child: CupertinoActivityIndicator(radius: 14),
            )
          else if (r.total == 0)
            _Empty('Bu davrda ma’lumot yo‘q'.tr)
          else ...[
            _SummaryCard(
              report: r,
              selected: _selected,
              onSelected: (i) =>
                  setState(() => _selected = i == _selected ? null : i),
            ),
            const SizedBox(height: AppSpacing.md),
            if (r.days.where((d) => d.total > 0).length > 1) ...[
              _Extremes(report: r),
              const SizedBox(height: AppSpacing.md),
            ],
            _AppsCard(apps: r.apps),
          ],
        ],
      ),
    );
  }
}

/// Ma'lumot yo'q: nima ko'rinishi va qachon kelishi aytiladi.
class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(text, style: AppTypography.h3),
          const SizedBox(height: AppSpacing.lg),
          for (final (icon, line) in [
            (CupertinoIcons.chart_bar, 'Kunlar bo‘yicha ekran vaqti'.tr),
            (
              CupertinoIcons.square_grid_2x2,
              'Eng ko‘p ishlatilgan ilovalar'.tr,
            ),
            (
              CupertinoIcons.arrow_right_arrow_left,
              'Oldingi haftaga nisbatan o‘zgarish'.tr,
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Row(
                children: [
                  IconBadge(icon: icon),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(line, style: AppTypography.bodySmall)),
                ],
              ),
            ),
          Text(
            'Telefon bir kun ishlatilgach, ma’lumot shu yerda paydo bo‘ladi.'
                .tr,
            style: AppTypography.caption,
          ),
        ],
      ),
    );
  }
}

/// Qaysi farzand: avatari va ismi.
class _ChildChips extends StatelessWidget {
  const _ChildChips({
    required this.children,
    required this.selected,
    required this.onSelected,
  });

  final List<ChildProfile> children;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final c in children)
          Pressable(
            onTap: c.id == selected ? null : () => onSelected(c.id),
            selected: c.id == selected,
            child: Container(
              padding: const EdgeInsets.fromLTRB(5, 5, 16, 5),
              decoration: BoxDecoration(
                color: c.id == selected
                    ? AppColors.periwinkle
                    : AppColors.white,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: c.id == selected
                      ? AppColors.brandBlue
                      : AppColors.hairline,
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ChildAvatar(avatar: c.avatar, name: c.name, size: 36),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.report,
    required this.selected,
    required this.onSelected,
  });

  final UsageReport report;
  final int? selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final change = report.changePercent;
    final day = selected == null ? null : report.days[selected!];
    int sum(int Function(UsageDay) f) =>
        report.days.fold(0, (n, d) => n + f(d));
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            day == null ? 'Kuniga o‘rtacha'.tr : formatDay(day.day),
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          Text(
            formatMinutes(day?.total ?? report.average),
            style: AppTypography.display.copyWith(fontSize: 38, height: 1.2),
          ),
          Wrap(
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                trf('Jami: {0}', [formatMinutes(report.total)]),
                style: AppTypography.caption.copyWith(color: AppColors.slate),
              ),
              if (change != null)
                Text(
                  trf('{0}{1}% oldingi davrdan', [
                    if (change > 0) '+' else '−',
                    change.abs(),
                  ]),
                  style: AppTypography.caption.copyWith(
                    color: change > 0 ? AppColors.warnText : AppColors.mintText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _Bars(report: report, selected: selected, onSelected: onSelected),
          if (report.byCategory) ...[
            const SizedBox(height: AppSpacing.lg),
            CategoryShares(
              parts: usageCategories(
                social: sum((d) => d.social),
                games: sum((d) => d.games),
                video: sum((d) => d.video),
                other: sum((d) => d.other),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Eng ko'p va eng kam ishlatilgan kunlar.
class _Extremes extends StatelessWidget {
  const _Extremes({required this.report});

  final UsageReport report;

  @override
  Widget build(BuildContext context) {
    final days = [
      for (final d in report.days)
        if (d.total > 0) d,
    ]..sort((a, b) => b.total.compareTo(a.total));
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (label, icon, tone, d)) in [
            (
              'Eng ko‘p'.tr,
              CupertinoIcons.arrow_up_right,
              BadgeTone.orange,
              days.first,
            ),
            (
              'Eng kam'.tr,
              CupertinoIcons.arrow_down_right,
              BadgeTone.green,
              days.last,
            ),
          ].indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.md),
            Expanded(
              child: BentoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(icon: icon, tone: tone, size: 36),
                    const SizedBox(height: AppSpacing.md),
                    Text(label, style: AppTypography.caption),
                    Text(
                      formatDay(d.day),
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      formatMinutes(d.total),
                      style: AppTypography.h3.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kunlar bo'yicha ustunlar, turlari ustma-ust.
class _Bars extends StatelessWidget {
  const _Bars({
    required this.report,
    required this.selected,
    required this.onSelected,
  });

  static const double _height = 160;

  final UsageReport report;
  final int? selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final days = report.days;
    final peak = days.map((d) => d.total).fold(1, math.max);
    final week = days.length <= 7;
    final average = report.average;
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, d) in days.indexed)
          Expanded(
            child: Semantics(
              button: true,
              label: '${formatDay(d.day)}, ${formatMinutes(d.total)}',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(i),
                child: Column(
                  children: [
                    Container(
                      height: _height,
                      alignment: Alignment.bottomCenter,
                      padding: EdgeInsets.symmetric(horizontal: week ? 8 : 1.5),
                      child: Opacity(
                        opacity: selected == null || selected == i ? 1 : 0.35,
                        child: ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(week ? 8 : 2),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final (minutes, color) in [
                                (
                                  d.other,
                                  report.byCategory
                                      ? AppColors.chartOther
                                      : AppColors.chartSocial,
                                ),
                                (d.video, AppColors.chartVideo),
                                (d.games, AppColors.chartGames),
                                (d.social, AppColors.chartSocial),
                              ])
                                Container(
                                  height: _height * minutes / peak,
                                  color: color,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Container(height: 1, color: AppColors.divider),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 16,
                      // Oyda har beshinchi kun yoziladi, aks holda sig'maydi.
                      child: week || i % 5 == 0
                          ? OverflowBox(
                              maxWidth: 40,
                              child: Text(
                                week
                                    ? formatWeekdayShort(d.day)
                                    : '${d.day.day}',
                                textAlign: TextAlign.center,
                                style: AppTypography.caption.copyWith(
                                  fontSize: 12,
                                  height: 1.3,
                                  color: i == days.length - 1
                                      ? AppColors.brandBlue
                                      : null,
                                  fontWeight: i == days.length - 1
                                      ? FontWeight.w700
                                      : null,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
    // O'rtacha chizig'i: qaysi kun ko'p, qaysi kun kam ekani darhol ko'rinadi.
    return Stack(
      children: [
        row,
        if (average > 0)
          Positioned(
            left: 0,
            right: 0,
            top: _height * (1 - average / peak),
            child: IgnorePointer(
              child: CustomPaint(painter: _DashPainter(AppColors.ink)),
            ),
          ),
      ],
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 9) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + 5, size.width), 0),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

class _AppsCard extends StatelessWidget {
  const _AppsCard({required this.apps});

  final List<UsageApp> apps;

  @override
  Widget build(BuildContext context) {
    final peak = apps.map((a) => a.minutes).fold(1, math.max);
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Eng ko‘p ishlatilgan'.tr, style: AppTypography.h3),
          for (final a in apps)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Row(
                children: [
                  AppIcon(name: a.label, iconBase64: a.iconBase64, size: 36),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                a.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              formatMinutes(a.minutes),
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: a.minutes / peak,
                            minHeight: 5,
                            color: AppColors.brandBlue,
                            backgroundColor: AppColors.hairline,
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
    );
  }
}
