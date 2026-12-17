// Xush kelibsiz ekrani (rasmlar/2page.png, HUSHYOR.md §13.7.2).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:go_router/go_router.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.mist,
        body: CustomPaint(
          painter: const _WavesPainter(),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Brand(),
                  const SizedBox(height: AppSpacing.xl),
                  const Expanded(child: _HeroImage()),
                  const SizedBox(height: AppSpacing.xxl),
                  const _Headline(),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Ekran vaqtini nazorat qiling va\n'
                    'sog‘lom odatlarni shakllantiring.',
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(
                      color: AppColors.slate,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const _PageDots(count: 4, active: 0),
                  const SizedBox(height: AppSpacing.xl),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _GradientButton(
                          label: 'Boshlash',
                          onPressed: () => context.go('/mode-select'),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _SoftButton(
                          label: 'Hisobim bor',
                          onPressed: () => context.go('/login'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Yuqoridagi brend: ko'k kvadrat ichida logo + "Hushyor".
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.brandBlue, AppColors.brandBlueDeep],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.brandBlue.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Image.asset(
            'assets/images/logo.png',
            filterQuality: FilterQuality.high,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          'Hushyor',
          style: AppTypography.h1.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),
      ],
    );
  }
}

class _HeroImage extends StatelessWidget {
  const _HeroImage();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadii.bentoAll,
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlueDeep.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppRadii.bentoAll,
        child: Image.asset(
          'assets/images/onboarding_family.jpg',
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.2),
        ),
      ),
    );
  }
}

/// "Telefon sizni emas — siz telefonni boshqaring", "siz" tagida chiziq.
class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.h2.copyWith(
      fontSize: 28,
      height: 1.2,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.6,
    );
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          const TextSpan(text: 'Telefon sizni emas —\n'),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: CustomPaint(
              foregroundPainter: const _UnderlinePainter(),
              child: Text('siz', style: style),
            ),
          ),
          const TextSpan(text: ' telefonni boshqaring'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

class _UnderlinePainter extends CustomPainter {
  const _UnderlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.brandBlue.withValues(alpha: 0.75)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final y = size.height + 3;
    final path = Path()
      ..moveTo(0, y)
      ..quadraticBezierTo(size.width * 0.6, y - 4, size.width * 1.6, y);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.active});

  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          Container(
            width: 9,
            height: 9,
            margin: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i == active ? AppColors.brandBlue : AppColors.mistWave,
            ),
          ),
      ],
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadii.pill,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.brandBlue, AppColors.brandBlueDeep],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlue.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadii.pill,
          onTap: onPressed,
          child: SizedBox(
            height: 58,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: AppTypography.h3.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.white,
                  size: 26,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SoftButton extends StatelessWidget {
  const _SoftButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.periwinkle,
      borderRadius: AppRadii.pill,
      child: InkWell(
        borderRadius: AppRadii.pill,
        onTap: onPressed,
        child: SizedBox(
          height: 54,
          child: Center(
            child: Text(
              label,
              style: AppTypography.h3.copyWith(
                color: AppColors.brandBlueDeep,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fondagi yumshoq to'lqinlar: yuqori o'ng va pastki chap burchaklar.
class _WavesPainter extends CustomPainter {
  const _WavesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.mistWave.withValues(alpha: 0.7);
    final w = size.width;
    final h = size.height;

    final top = Path()
      ..moveTo(w * 0.55, 0)
      ..quadraticBezierTo(w * 0.75, h * 0.07, w, h * 0.12)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(top, paint);

    final bottom = Path()
      ..moveTo(0, h * 0.94)
      ..quadraticBezierTo(w * 0.2, h * 0.93, w * 0.55, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bottom, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
