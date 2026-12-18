// iOS uslubidagi gradient belgilar: IconBadge, PersonAvatar, BrandMark.
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/typography.dart';

enum BadgeTone {
  blue(Color(0xFF5B93FF), AppColors.brandBlue),
  violet(Color(0xFFAE97FF), Color(0xFF6E52F2)),
  orange(Color(0xFFFFA04A), Color(0xFFF96A12)),
  cyan(Color(0xFF4ED8E6), Color(0xFF0AA5BA)),
  green(Color(0xFF63D68C), AppColors.green),
  crimson(Color(0xFFF4547A), AppColors.crimson),
  telegram(Color(0xFF4FBDF0), Color(0xFF1E93D6));

  const BadgeTone(this.light, this.deep);

  final Color light;
  final Color deep;

  LinearGradient get gradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [light, deep],
      );
}

class IconBadge extends StatelessWidget {
  const IconBadge({
    required this.icon,
    this.tone = BadgeTone.blue,
    this.size = 40,
    super.key,
  });

  final IconData icon;
  final BadgeTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: tone.gradient,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: tone.deep.withValues(alpha: 0.25),
            blurRadius: size * 0.28,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: Icon(icon, color: AppColors.white, size: size * 0.54),
    );
  }
}

/// Ismning bosh harfi bilan avatar (dumaloq yoki yumaloq-kvadrat).
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    required this.name,
    this.size = 48,
    this.tone = BadgeTone.blue,
    this.circle = true,
    super.key,
  });

  final String? name;
  final double size;
  final BadgeTone tone;
  final bool circle;

  /// Har farzandga tartib bo'yicha o'z rangi.
  static BadgeTone toneAt(int i) => const [
        BadgeTone.blue,
        BadgeTone.violet,
        BadgeTone.cyan,
        BadgeTone.orange,
      ][i % 4];

  @override
  Widget build(BuildContext context) {
    final n = name?.trim() ?? '';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: tone.gradient,
        borderRadius: BorderRadius.circular(circle ? size / 2 : size * 0.3),
      ),
      child: ExcludeSemantics(
        child: Text(
          n.isEmpty ? '?' : n.characters.first.toUpperCase(),
          textScaler: TextScaler.noScaling,
          style: AppTypography.h3.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.44,
            height: 1,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}

/// Ko'k kvadrat ichida logo va "Hushyor" yozuvi.
class BrandMark extends StatelessWidget {
  const BrandMark({this.size = 34, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(size * 0.17),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF3F7BFF), AppColors.brandBlueDeep],
            ),
            borderRadius: BorderRadius.circular(size * 0.28),
          ),
          child: Image.asset(
            'assets/images/logo.png',
          ),
        ),
        SizedBox(width: size * 0.26),
        Text(
          'Hushyor',
          style: AppTypography.h1.copyWith(
            fontSize: size * 0.62,
            height: 1.1,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}
