// Belgilar: IconBadge, PersonAvatar, BrandMark.
import 'package:flutter/cupertino.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/typography.dart';

enum BadgeTone {
  blue(Color(0xFF5B93FF), Color(0xFF1E5BFF)),
  violet(Color(0xFFAE97FF), Color(0xFF6E52F2)),
  orange(Color(0xFFFFA04A), Color(0xFFF96A12)),
  cyan(Color(0xFF4ED8E6), Color(0xFF0AA5BA)),
  green(Color(0xFF63D68C), Color(0xFF2FB463)),
  crimson(Color(0xFFF4547A), Color(0xFFE11D48)),
  telegram(Color(0xFF4FBDF0), Color(0xFF1E93D6));

  const BadgeTone(this.light, this.deep);

  final Color light;
  final Color deep;

  /// Nishon foni va undagi belgi: ikkala mavzuda ham o'qiladi.
  Color get soft => deep.withValues(alpha: AppColors.isDark ? 0.24 : 0.10);
  Color get ink => AppColors.isDark ? light : deep;

  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [light, deep],
  );
}

/// Nishonda to'la belgi o'rniga ingichka chiziqlisi chiqadi.
final Map<IconData, IconData> _line = {
  CupertinoIcons.location_solid: CupertinoIcons.placemark,
  CupertinoIcons.checkmark_shield_fill: CupertinoIcons.checkmark_shield,
  CupertinoIcons.moon_fill: CupertinoIcons.moon,
  CupertinoIcons.moon_stars_fill: CupertinoIcons.moon_stars,
  CupertinoIcons.book_fill: CupertinoIcons.book,
  CupertinoIcons.house_fill: CupertinoIcons.house,
  CupertinoIcons.bell_fill: CupertinoIcons.bell,
  CupertinoIcons.lock_fill: CupertinoIcons.lock,
  CupertinoIcons.camera_fill: CupertinoIcons.camera,
  CupertinoIcons.chart_bar_alt_fill: CupertinoIcons.chart_bar,
  CupertinoIcons.exclamationmark_shield_fill:
      CupertinoIcons.exclamationmark_shield,
  CupertinoIcons.shield_fill: CupertinoIcons.shield,
  CupertinoIcons.person_badge_plus_fill: CupertinoIcons.person_badge_plus,
  CupertinoIcons.person_2_fill: CupertinoIcons.person_2,
  CupertinoIcons.question_circle_fill: CupertinoIcons.question_circle,
  CupertinoIcons.trash_fill: CupertinoIcons.trash,
  CupertinoIcons.arrow_right_circle_fill: CupertinoIcons.arrow_right_circle,
  CupertinoIcons.clock_fill: CupertinoIcons.clock,
  CupertinoIcons.timer_fill: CupertinoIcons.timer,
  CupertinoIcons.pause_circle_fill: CupertinoIcons.pause_circle,
  CupertinoIcons.square_grid_2x2_fill: CupertinoIcons.square_grid_2x2,
  CupertinoIcons.paperplane_fill: CupertinoIcons.paperplane,
  CupertinoIcons.chat_bubble_2_fill: CupertinoIcons.chat_bubble_2,
};

/// Och rangli yumaloq kvadratda ingichka belgi.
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
        color: tone.soft,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(_line[icon] ?? icon, color: tone.ink, size: size * 0.52),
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
    this.filled = false,
    super.key,
  });

  final String? name;
  final double size;
  final BadgeTone tone;
  final bool circle;

  /// To'la rangli fon, oq harf.
  final bool filled;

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
    final ink = filled ? AppColors.onBrand : tone.ink;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? null : tone.soft,
        gradient: filled ? tone.gradient : null,
        borderRadius: BorderRadius.circular(circle ? size / 2 : size * 0.3),
      ),
      child: ExcludeSemantics(
        child: n.isEmpty
            ? Icon(CupertinoIcons.person, color: ink, size: size * 0.5)
            : Text(
                n.characters.first.toUpperCase(),
                textScaler: TextScaler.noScaling,
                style: AppTypography.h3.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w700,
                  fontSize: size * 0.42,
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
  const BrandMark({this.size = 34, this.onDark = false, super.key});

  final double size;
  final bool onDark;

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
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [const Color(0xFF3F7BFF), AppColors.brandBlueDeep],
            ),
            borderRadius: BorderRadius.circular(size * 0.28),
          ),
          child: Image.asset('assets/images/logo.png'),
        ),
        SizedBox(width: size * 0.26),
        Text(
          'Hushyor',
          style: AppTypography.h1.copyWith(
            color: onDark ? AppColors.onBrand : null,
            fontSize: size * 0.62,
            height: 1.1,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}
