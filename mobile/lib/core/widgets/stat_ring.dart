// StatRing — doira progress, kobalt karta ustida oq (HUSHYOR.md §13.4).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/typography.dart';

class StatRing extends StatelessWidget {
  const StatRing({
    required this.value,
    required this.label,
    this.size = 108,
    this.strokeWidth = 12,
    super.key,
  });

  /// 0..1 oralig'ida. 1 dan oshsa — limit oshgan (halqa to'la, coral).
  final double value;
  final String label;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(value: v, strokeWidth: strokeWidth),
          child: Center(
            child: Text(
              label,
              style: AppTypography.h3.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.value, required this.strokeWidth});

  final double value;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(strokeWidth / 2);
    final track = Paint()
      ..color = AppColors.cobaltDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, track);

    final progress = Paint()
      ..color = value > 1 ? AppColors.coral : AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      math.pi * 2 * value.clamp(0, 1),
      false,
      progress,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value;
}
