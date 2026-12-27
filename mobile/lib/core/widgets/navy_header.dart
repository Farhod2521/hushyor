// NavyHeader — sahifa tepasidagi to'q ko'k panel; HourBars va UsageRing —
// undagi va kartalardagi ekran vaqti grafiklari.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';

/// Panel o'z chegarasidan [overlap] piksel pastga chiziladi: undan keyingi
/// karta panel ustiga chiqib turadi.
class NavyHeader extends StatelessWidget {
  const NavyHeader({required this.child, this.overlap = 44, super.key});

  final Widget child;
  final double overlap;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CustomPaint(
        painter: _NavyPainter(overlap),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            MediaQuery.viewPaddingOf(context).top + AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _NavyPainter extends CustomPainter {
  const _NavyPainter(this.overlap);

  /// Ro'yxat pastga tortilganda ham tepada bo'sh joy ko'rinmasin.
  static const double _above = 600;

  final double overlap;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(0, 0, size.width, size.height + overlap);
    canvas
      ..drawRect(
        Rect.fromLTRB(0, -_above, size.width, 1),
        Paint()..color = AppColors.navy,
      )
      ..drawRRect(
        RRect.fromRectAndCorners(
          rect,
          bottomLeft: const Radius.circular(28),
          bottomRight: const Radius.circular(28),
        ),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.navy, AppColors.navyLight],
          ).createShader(rect),
      );
  }

  @override
  bool shouldRepaint(_NavyPainter old) => old.overlap != overlap;
}

/// Kun davomida soatma-soat ishlatilgan daqiqalar.
class HourBars extends StatelessWidget {
  const HourBars({
    required this.minutes,
    this.height = 96,
    this.color,
    this.labelColor,
    this.trackColor,
    super.key,
  });

  /// Soat (0–23) → daqiqa.
  final Map<int, int> minutes;
  final double height;
  final Color? color;
  final Color? labelColor;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    // Tun odatda bo'sh: grafik 6:00 dan, undan oldin ishlatilgan bo'lsa —
    // o'sha soatdan boshlanadi.
    final used = [
      for (final e in minutes.entries)
        if (e.value > 0) e.key,
    ];
    final from = used.fold(6, math.min);
    final peak = math.max(30, minutes.values.fold(0, math.max));
    return ExcludeSemantics(
      child: Column(
        children: [
          SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var h = from; h < 24; h++)
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      height: math.max(3, height * (minutes[h] ?? 0) / peak),
                      decoration: BoxDecoration(
                        color: (minutes[h] ?? 0) == 0
                            ? trackColor ?? AppColors.hairline
                            : color ?? AppColors.brandBlue,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                          bottom: Radius.circular(1),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final h in [from, (from + 23) ~/ 2, 23])
                Text(
                  '${h.toString().padLeft(2, '0')}:00',
                  style: AppTypography.caption.copyWith(color: labelColor),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Limitning necha foizi ishlatilgani.
class UsageRing extends StatelessWidget {
  const UsageRing({
    required this.value,
    required this.color,
    this.size = 88,
    super.key,
  });

  /// 0–1 va undan ortiq (limit oshgan).
  final double value;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: size - 9,
            child: CircularProgressIndicator(
              value: value.clamp(0, 1),
              strokeWidth: 9,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: AppColors.onBrand.withValues(alpha: 0.16),
            ),
          ),
          Text(
            '${(value * 100).round()}%',
            textScaler: TextScaler.noScaling,
            style: AppTypography.h3.copyWith(
              color: AppColors.onBrand,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
