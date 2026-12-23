// BentoCard — katta yumaloq karta; HGroup — iOS ro'yxati (HUSHYOR.md §13.4).
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/shadows.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';

class BentoCard extends StatelessWidget {
  const BentoCard({
    required this.child,
    this.color,
    this.gradient,
    this.border,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    super.key,
  });

  final Widget child;
  final Color? color;
  final Gradient? gradient;
  final Color? border;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  static const BorderRadius radius = BorderRadius.all(Radius.circular(24));

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? AppColors.white) : null,
        gradient: gradient,
        borderRadius: radius,
        border: border == null
            ? Border.all(color: AppColors.cardBorder)
            : Border.all(color: border!, width: 1.5),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Pressable(onTap: onTap, child: card);
  }
}

/// Kichik bosh harfli bo'lim sarlavhasi.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xxl,
        AppSpacing.lg,
        AppSpacing.sm + 2,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text.toUpperCase(),
          style: AppTypography.caption.copyWith(
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }
}

class HRow {
  const HRow({
    required this.icon,
    required this.tone,
    required this.label,
    required this.onTap,
    this.value,
  });

  final IconData icon;
  final BadgeTone tone;
  final String label;
  final String? value;
  final VoidCallback onTap;
}

/// Chiziqlar bilan ajratilgan qatorlar guruhi.
class HGroup extends StatelessWidget {
  const HGroup({required this.rows, super.key});

  final List<HRow> rows;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        children: [
          for (final (i, r) in rows.indexed) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.only(left: 70),
                child: Divider(height: 1, color: AppColors.hairline),
              ),
            Pressable(
              onTap: r.onTap,
              scale: 0.985,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    IconBadge(icon: r.icon, tone: r.tone, size: 38),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Text(
                        r.label,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (r.value != null)
                      Text(
                        r.value!,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
