// EmptyState — bo'sh holat ko'rinishi (HUSHYOR.md §12.4, §13.4).
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.text,
    this.tone = BadgeTone.blue,
    this.chip,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String title;
  final String text;
  final BadgeTone tone;
  final String? chip;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OrbitArt(icon: icon, tone: tone),
            const SizedBox(height: AppSpacing.xl),
            if (chip != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 6,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.periwinkle,
                  borderRadius: AppRadii.pill,
                ),
                child: Text(
                  chip!,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.brandBlueDeep,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Text(title, textAlign: TextAlign.center, style: AppTypography.h2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: AppColors.slate),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: AppSpacing.xxl),
              HButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// Katta ikonka, atrofida yumshoq halqalar va kichik nuqtalar.
class OrbitArt extends StatelessWidget {
  const OrbitArt({
    required this.icon,
    this.tone = BadgeTone.blue,
    this.size = 220,
    super.key,
  });

  final IconData icon;
  final BadgeTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _OrbitPainter(tone),
        child: Center(
          child: IconBadge(icon: icon, tone: tone, size: size * 0.42),
        ),
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  const _OrbitPainter(this.tone);

  final BadgeTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    for (final (k, a) in [(1.0, 0.07), (0.76, 0.10)]) {
      canvas.drawCircle(
        c,
        r * k,
        Paint()..color = tone.deep.withValues(alpha: a),
      );
    }
    canvas.drawCircle(
      c,
      r * 0.88,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = tone.deep.withValues(alpha: 0.16),
    );
    // Nuqtalar aynan orbita chizig'ida turadi.
    for (final (angle, s, color) in [
      (-0.6, 6.5, AppColors.chartVideo),
      (2.7, 8.0, AppColors.chartSocial),
      (-2.2, 4.5, AppColors.chartGames),
    ]) {
      canvas.drawCircle(
        c + Offset.fromDirection(angle, r * 0.88),
        s,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => old.tone != tone;
}
