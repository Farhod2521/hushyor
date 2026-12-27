// SoftBackground — och fon, yuqori burchakda bitta yumshoq nur.
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import 'package:hushyor/core/l10n/l10n.dart';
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
        RepaintBoundary(
          child: CustomPaint(painter: _GlowPainter(dark: AppColors.isDark)),
        ),
        child,
      ],
    );
  }
}

class _GlowPainter extends CustomPainter {
  const _GlowPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.mist);
    final glows = dark
        ? const [(1.0, 0.0, 0.95, Color(0x332F5BFF))]
        : const [(1.0, 0.0, 0.9, Color(0x2E9DB8FF))];
    for (final (x, y, r, color) in glows) {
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
  bool shouldRepaint(_GlowPainter old) => old.dark != dark;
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
      semanticLabel: 'Orqaga'.tr,
      onTap: () => context.canPop() ? context.pop() : context.go(fallback),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.white,
          shape: BoxShape.circle,
          boxShadow: AppShadows.card,
        ),
        child: const Icon(CupertinoIcons.chevron_back, size: 22),
      ),
    );
  }
}
