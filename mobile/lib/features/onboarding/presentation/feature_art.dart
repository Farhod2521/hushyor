// FeatureArt — onboarding illyustratsiyasi: ko'k panel, halqalar, katta belgi
// va atrofida suzib yuruvchi kichik kartalar.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';

class FeatureChip {
  const FeatureChip(this.label, this.value, this.icon);

  final String label;
  final String value;
  final IconData icon;
}

class FeatureArt extends StatefulWidget {
  const FeatureArt({
    required this.icon,
    required this.tone,
    required this.chips,
    super.key,
  });

  final IconData icon;
  final BadgeTone tone;

  /// Aniq 3 ta: yuqori chap, o'rta o'ng, pastki chap.
  final List<FeatureChip> chips;

  @override
  State<FeatureArt> createState() => _FeatureArtState();
}

class _FeatureArtState extends State<FeatureArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  static const _places = [
    Alignment(-0.82, -0.88),
    Alignment(0.86, -0.56),
    Alignment(-0.5, 0.86),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  Widget _floating(int phase, double amount, Widget child) => AnimatedBuilder(
        animation: _float,
        builder: (context, child) => Transform.translate(
          offset: Offset(
            0,
            math.sin(_float.value * 2 * math.pi + phase * 2.1) * amount,
          ),
          child: child,
        ),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadii.bentoAll,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: _PanelPainter()),
          Center(
            child: _floating(
              0,
              5,
              IconBadge(icon: widget.icon, tone: widget.tone, size: 116),
            ),
          ),
          for (final (i, chip) in widget.chips.indexed)
            Align(
              alignment: _places[i],
              child: _floating(i + 1, 4, _ChipCard(chip, widget.tone)),
            ),
        ],
      ),
    );
  }
}

class _ChipCard extends StatelessWidget {
  const _ChipCard(this.chip, this.tone);

  final FeatureChip chip;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, AppSpacing.lg, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33061A66),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconBadge(icon: chip.icon, tone: tone, size: 34),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                chip.label,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, height: 1.25),
              ),
              Text(
                chip.value,
                style: AppTypography.bodySmall.copyWith(
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PanelPainter extends CustomPainter {
  const _PanelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4A86FF), AppColors.brandBlueDeep],
        ).createShader(rect),
    );
    final glow = Offset(size.width * 0.95, size.height * 0.05);
    canvas.drawCircle(
      glow,
      size.width * 0.7,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x9966D0FF), Color(0x0066D0FF)],
        ).createShader(Rect.fromCircle(center: glow, radius: size.width * 0.7)),
    );
    final c = size.center(Offset.zero);
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        c,
        size.width * (0.24 + i * 0.13),
        Paint()..color = AppColors.white.withValues(alpha: 0.06),
      );
    }
  }

  @override
  bool shouldRepaint(_PanelPainter old) => false;
}
