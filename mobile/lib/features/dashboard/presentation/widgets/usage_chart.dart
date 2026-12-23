// UsageChart — kun soatlari bo'yicha ekran vaqti (kategoriyalar ustma-ust).
//
// Ustunga bosilsa yoki barmoq surilsa, o'sha soat tafsiloti chiqadi.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';

class UsageChart extends StatefulWidget {
  const UsageChart({required this.hours, super.key});

  final List<HourUsage> hours;

  @override
  State<UsageChart> createState() => _UsageChartState();
}

class _UsageChartState extends State<UsageChart> {
  /// Ota widget balandlik bermasa ishlatiladigan balandlik.
  static const double _height = 158;
  int? _selected;

  @override
  void didUpdateWidget(UsageChart old) {
    super.didUpdateWidget(old);
    if (old.hours != widget.hours) _selected = null;
  }

  void _pick(double dx, double width) {
    final slot = (width - _ChartPainter.axis) / widget.hours.length;
    final i = ((dx - _ChartPainter.axis) / slot).floor().clamp(
      0,
      widget.hours.length - 1,
    );
    if (i == _selected) return;
    HapticFeedback.selectionClick();
    setState(() => _selected = i);
  }

  @override
  Widget build(BuildContext context) {
    final hours = widget.hours;
    if (hours.isEmpty) return const SizedBox(height: _height);
    final peak = hours.map((h) => h.total).reduce(math.max);
    final top = const [
      10,
      20,
      30,
      60,
    ].firstWhere((s) => s >= peak, orElse: () => 60);
    final busiest = hours.firstWhere((h) => h.total == peak);

    return Semantics(
      label: trf(
        'Soatlar bo‘yicha grafik. Eng faol vaqt '
        '{0}:00, {1}',
        [busiest.hour, formatMinutes(peak)],
      ),
      child: LayoutBuilder(
        builder: (context, box) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            final before = _selected;
            _pick(d.localPosition.dx, box.maxWidth);
            // Tanlangan ustunga qayta bosish tanlovni bekor qiladi.
            if (before != null && before == _selected) {
              setState(() => _selected = null);
            }
          },
          onHorizontalDragUpdate: (d) =>
              _pick(d.localPosition.dx, box.maxWidth),
          child: TweenAnimationBuilder<double>(
            key: ObjectKey(hours),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) => CustomPaint(
              size: Size(
                box.maxWidth,
                box.hasBoundedHeight ? box.maxHeight : _height,
              ),
              painter: _ChartPainter(
                hours: hours,
                top: top,
                progress: t,
                selected: _selected,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({
    required this.hours,
    required this.top,
    required this.progress,
    required this.selected,
  });

  final List<HourUsage> hours;
  final int top;
  final double progress;
  final int? selected;

  static const double axis = 42;
  static const double _head = 12;
  static const double _foot = 24;

  void _text(
    Canvas canvas,
    String s,
    Offset at, {
    double anchor = 0,
    Color? color,
    FontWeight weight = FontWeight.w400,
    double size = 11,
  }) {
    final p = TextPainter(
      text: TextSpan(
        text: s,
        style: AppTypography.caption.copyWith(
          fontSize: size,
          height: 1.2,
          color: color ?? AppColors.muted,
          fontWeight: weight,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(canvas, at - Offset(p.width * anchor, p.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final base = size.height - _foot;
    final plot = base - _head;
    final slot = (size.width - axis) / hours.length;
    final bar = math.min(slot * 0.68, 20).toDouble();

    for (final k in [0, top ~/ 2, top]) {
      final y = base - plot * k / top;
      canvas.drawLine(
        Offset(axis, y),
        Offset(size.width, y),
        Paint()
          ..color = k == 0 ? AppColors.divider : AppColors.hairline
          ..strokeWidth = 1,
      );
      _text(canvas, k == 0 ? '0' : trf('{0} daq', [k]), Offset(0, y));
    }

    for (final (i, h) in hours.indexed) {
      final cx = axis + slot * (i + 0.5);
      if (i.isEven) {
        _text(
          canvas,
          h.hour.toString().padLeft(2, '0'),
          Offset(cx, base + 14),
          anchor: 0.5,
          color: i == selected ? AppColors.ink : AppColors.muted,
          weight: i == selected ? FontWeight.w600 : FontWeight.w400,
        );
      }
      // Ustunlar chapdan o'ngga navbat bilan o'sadi.
      final local = ((progress * 1.6) - i / hours.length * 0.6).clamp(0.0, 1.0);
      final total = plot * h.total / top * local;
      if (total < 1) continue;

      final dim = selected != null && selected != i;
      canvas
        ..save()
        ..clipRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(cx - bar / 2, base - total, bar, total),
            topLeft: const Radius.circular(4),
            topRight: const Radius.circular(4),
          ),
        );
      var y = base;
      for (final (m, color) in [
        (h.social, AppColors.chartSocial),
        (h.games, AppColors.chartGames),
        (h.video, AppColors.chartVideo),
        (h.other, AppColors.chartOther),
      ]) {
        if (m == 0) continue;
        final part = plot * m / top * local;
        canvas.drawRect(
          Rect.fromLTRB(cx - bar / 2, y - part, cx + bar / 2, y),
          Paint()..color = color.withValues(alpha: dim ? 0.28 : 1),
        );
        y -= part;
        // Bo'laklar orasidagi oq chiziq.
        canvas.drawRect(
          Rect.fromLTWH(cx - bar / 2, y - 0.75, bar, 1.5),
          Paint()..color = AppColors.white,
        );
      }
      canvas.restore();
    }

    final s = selected;
    if (s != null) _tooltip(canvas, size, s, slot);
  }

  void _tooltip(Canvas canvas, Size size, int i, double slot) {
    final h = hours[i];
    final from = h.hour.toString().padLeft(2, '0');
    final to = (h.hour + 1).toString().padLeft(2, '0');
    final p = TextPainter(
      text: TextSpan(
        style: AppTypography.caption.copyWith(
          color: AppColors.white,
          fontSize: 12,
          height: 1.2,
          fontWeight: FontWeight.w600,
        ),
        text: '$from:00–$to:00 · ${formatMinutes(h.total)}',
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = p.width + 20;
    final cx = axis + slot * (i + 0.5);
    final left = (cx - w / 2).clamp(0.0, size.width - w);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, -18, w, 26),
        const Radius.circular(9),
      ),
      Paint()..color = AppColors.ink,
    );
    p.paint(canvas, Offset(left + 10, -18 + (26 - p.height) / 2));
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.progress != progress ||
      old.selected != selected ||
      old.hours != hours;
}
