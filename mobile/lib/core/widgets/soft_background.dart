// SoftBackground — och fon ustidagi juda yumshoq rangli nurlar.
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/shadows.dart';
import 'package:hushyor/core/widgets/pressable.dart';

class SoftBackground extends StatelessWidget {
  const SoftBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(child: CustomPaint(painter: _GlowPainter())),
        child,
      ],
    );
  }
}

class _GlowPainter extends CustomPainter {
  const _GlowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.mist);
    for (final (x, y, r, color) in [
      (1.0, 0.02, 0.95, const Color(0x4D9DB8FF)),
      (0.0, 0.38, 0.8, const Color(0x33C3B0FF)),
      (1.0, 0.85, 0.8, const Color(0x2E8FD8FF)),
    ]) {
      final c = Offset(size.width * x, size.height * y);
      final radius = size.width * r;
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: c, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_GlowPainter old) => false;
}

/// Ekran tepasidagi dumaloq "orqaga" tugmasi.
class RoundBackButton extends StatelessWidget {
  const RoundBackButton({required this.fallback, super.key});

  /// Orqada ekran bo'lmasa shu marshrut ochiladi.
  final String fallback;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scale: 0.9,
      semanticLabel: 'Orqaga',
      onTap: () => context.canPop() ? context.pop() : context.go(fallback),
      child: Container(
        width: 48,
        height: 48,
        decoration: const BoxDecoration(
          color: AppColors.white,
          shape: BoxShape.circle,
          boxShadow: AppShadows.card,
        ),
        child: const Icon(CupertinoIcons.chevron_back, size: 22),
      ),
    );
  }
}
