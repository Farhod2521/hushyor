// Farzand sahifasi kartalari: profil, bugungi ekran vaqti va bo'lim
// tugmalari (Ilovalar, Telegram, Sayt hisobot).
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Icons;

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/shadows.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/child_avatar.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/stat_ring.dart';
import 'package:hushyor/features/apps/presentation/apps_page.dart';
import 'package:hushyor/features/apps/presentation/apps_tab.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/home_family.dart';

class ProfileCard extends StatelessWidget {
  const ProfileCard({
    required this.profile,
    required this.index,
    required this.summary,
    super.key,
  });

  final ChildProfile profile;
  final int index;
  final DashboardSummary? summary;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final battery = s?.batteryPercent;
    final android = androidVersionName(s?.androidSdk);
    final online = profile.isOnline;
    final girl = isGirlAvatar(profile.avatar);
    final blob = girl
        ? const [Color(0xFFFFE1EC), Color(0xFFFFC2D7)]
        : const [Color(0xFFDDE8FF), Color(0xFFB9CEFF)];
    return BentoCard(
      padding: EdgeInsets.zero,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.white, AppColors.tintBlue],
      ),
      child: ClipRRect(
        borderRadius: BentoCard.radius,
        child: Stack(
          children: [
            // O'ng tomondagi och bezak doiralari.
            Positioned(
              right: -46,
              top: -30,
              child: _SoftCircle(size: 150, color: blob.first),
            ),
            Positioned(
              right: 40,
              bottom: -60,
              child: _SoftCircle(size: 110, color: blob.first),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  _BlobAvatar(
                    avatar: profile.avatar,
                    name: profile.name,
                    colors: blob,
                    tone: PersonAvatar.toneAt(index),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.h2.copyWith(
                            fontSize: 21,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '● ',
                                style: TextStyle(
                                  color: online
                                      ? AppColors.green
                                      : AppColors.chartOther,
                                ),
                              ),
                              TextSpan(
                                text: presenceLabel(profile),
                                style: TextStyle(
                                  color: online
                                      ? AppColors.mintText
                                      : AppColors.slate,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (s?.deviceModel case final m?)
                                TextSpan(text: '  ·  $m'),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(fontSize: 12.5),
                        ),
                        if (battery != null || android != null) ...[
                          const SizedBox(height: AppSpacing.sm + 2),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (battery != null)
                                _Pill(
                                  icon: battery <= 20
                                      ? CupertinoIcons.battery_25_percent
                                      : CupertinoIcons.battery_75_percent,
                                  label: '$battery%',
                                  color: battery <= 20
                                      ? AppColors.crimson
                                      : AppColors.mintText,
                                  background: battery <= 20
                                      ? AppColors.crimsonSoft
                                      : AppColors.greenSoft,
                                ),
                              if (android != null)
                                _Pill(
                                  icon: Icons.android,
                                  label: android,
                                  color: AppColors.mintText,
                                  background: AppColors.greenSoft,
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: background, borderRadius: AppRadii.pill),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: color,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SoftCircle extends StatelessWidget {
  const _SoftCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: AppColors.isDark ? 0.08 : 0.45),
      ),
    );
  }
}

/// Avatar rasmi orqasida yumaloq "dog'" shakli (o'g'il — ko'k, qiz — pushti).
class _BlobAvatar extends StatelessWidget {
  const _BlobAvatar({
    required this.avatar,
    required this.name,
    required this.colors,
    required this.tone,
  });

  static const double size = 118;

  final String avatar;
  final String name;
  final List<Color> colors;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final asset = avatarAsset(avatar);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: CustomPaint(painter: _BlobPainter(colors))),
          if (asset != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Image.asset(
                asset,
                width: size * 0.92,
                height: size * 0.92,
                fit: BoxFit.contain,
                cacheWidth: (size * 3).round(),
              ),
            )
          else
            PersonAvatar(name: name, size: size * 0.62, tone: tone),
        ],
      ),
    );
  }
}

class _BlobPainter extends CustomPainter {
  const _BlobPainter(this.colors);

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Biroz qiyshiq, silliq dog' (to'rt kubik egri chiziq).
    final path = Path()
      ..moveTo(w * 0.52, h * 0.06)
      ..cubicTo(w * 0.80, h * 0.02, w * 0.98, h * 0.22, w * 0.96, h * 0.50)
      ..cubicTo(w * 0.95, h * 0.80, w * 0.74, h * 0.97, w * 0.48, h * 0.95)
      ..cubicTo(w * 0.20, h * 0.94, w * 0.02, h * 0.76, w * 0.05, h * 0.48)
      ..cubicTo(w * 0.08, h * 0.20, w * 0.26, h * 0.09, w * 0.52, h * 0.06)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_BlobPainter old) => old.colors != colors;
}

/// Bugungi ekran vaqti: katta raqam, limit chizig'i va foiz halqasi.
class ScreenTimeCard extends StatelessWidget {
  const ScreenTimeCard({required this.summary, super.key});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final minutes = summary.screenTimeMinutes;
    final limit = summary.limitMinutes == 0 ? null : summary.limitMinutes;
    final ratio = limit == null ? 0.0 : minutes / limit;
    final over = ratio > 1;
    return BentoCard(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PanelHeader(
                  title: 'Bugungi ekran vaqti'.tr,
                  icon: CupertinoIcons.device_phone_portrait,
                  chevron: false,
                ),
                const SizedBox(height: AppSpacing.sm),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatMinutesLong(minutes),
                    style: AppTypography.h2.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  limit == null
                      ? 'Kunlik limit qo‘yilmagan'.tr
                      : trf('Kunlik limit: {0}', [formatLimit(limit)]),
                  style: AppTypography.caption.copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: AppSpacing.sm),
                ProgressLine(
                  value: limit == null ? minutes / (8 * 60) : ratio,
                  over: over,
                  height: 9,
                  color: AppColors.brandBlue,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          StatRings(
            size: 96,
            rings: [
              RingData(
                value: limit == null ? 0 : ratio,
                color: over ? AppColors.coral : AppColors.brandBlue,
              ),
            ],
            child: limit == null
                ? Text(
                    'Limitsiz'.tr,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                : Text(
                    '${(ratio * 100).round()}%',
                    style: AppTypography.h3.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Bo'lim tugmasi: rangli belgi, sarlavha, izoh, "→" va fonda katta och belgi.
class SectionCard extends StatelessWidget {
  const SectionCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.colors,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String text;
  final List<Color> colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = colors.last;
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: title,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(
                accent.withValues(alpha: selected ? 0.10 : 0.04),
                AppColors.white,
              ),
              Color.alphaBlend(
                accent.withValues(alpha: selected ? 0.18 : 0.08),
                AppColors.white,
              ),
            ],
          ),
          border: Border.all(
            color: selected ? accent.withValues(alpha: 0.7) : AppColors.white,
            width: selected ? 1.8 : 1.2,
          ),
          boxShadow: AppShadows.card,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            children: [
              Positioned(
                right: -8,
                bottom: -8,
                child: Icon(
                  icon,
                  size: 50,
                  color: accent.withValues(alpha: 0.09),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: colors,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Icon(icon, size: 19, color: AppColors.onBrand),
                        ),
                        const Spacer(),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected ? accent : AppColors.white,
                          ),
                          child: AnimatedRotation(
                            turns: selected ? 0.25 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              CupertinoIcons.chevron_right,
                              size: 11,
                              color: selected ? AppColors.onBrand : accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      title,
                      maxLines: 2,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.ink,
                        fontSize: 13.5,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontSize: 10.5,
                        height: 1.2,
                        color: AppColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
