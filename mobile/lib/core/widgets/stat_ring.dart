// StatRings — ichma-ich joylashgan doira progresslar (HUSHYOR.md §13.4).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';

class RingData {
  const RingData({required this.value, required this.color});

  /// 0..1 ulush (1 dan oshsa halqa to'la chiziladi).
  final double value;
  final Color color;
}

class StatRings extends StatelessWidget {
  const StatRings({
    required this.rings,
    this.child,
    this.size = 128,
    super.key,
  });

  /// Tashqaridan ichkariga.
  final List<RingData> rings;
  final Widget? child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey([for (final r in rings) r.value].join('/')),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingsPainter(rings, t),
          child: Center(child: child),
        ),
      ),
      child: child,
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter(this.rings, this.t);

  final List<RingData> rings;
  final double t;

  static const double _stroke = 12;
  static const double _gap = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (final (i, ring) in rings.indexed) {
      final r = size.width / 2 - _stroke / 2 - i * (_stroke + _gap);
      final rect = Rect.fromCircle(center: c, radius: r);
      Paint line() => Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawCircle(
        c,
        r,
        line()..color = ring.color.withValues(alpha: 0.18),
      );
      final v = ring.value.clamp(0.0, 1.0) * t;
      if (v <= 0) continue;
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * v,
        false,
        line()
          ..shader = LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Color.lerp(ring.color, AppColors.onBrand, 0.25)!,
              ring.color,
            ],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.t != t || old.rings != rings;
}
