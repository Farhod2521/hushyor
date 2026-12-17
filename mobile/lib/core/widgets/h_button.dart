// HButton — asosiy tugma komponenti (HUSHYOR.md §13.4).
//
// Variantlar: primary (cobalt+oq), secondary (lavender+cobalt),
// danger (crimson outline), text (text-link).
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';

enum HButtonVariant { primary, secondary, danger, text }

class HButton extends StatelessWidget {
  const HButton({
    required this.label,
    required this.onPressed,
    this.variant = HButtonVariant.primary,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final HButtonVariant variant;

  static const double _height = 58;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, BorderSide side) = switch (variant) {
      HButtonVariant.primary => (
        AppColors.cobalt,
        AppColors.white,
        BorderSide.none,
      ),
      HButtonVariant.secondary => (
        AppColors.lavender,
        AppColors.cobalt,
        BorderSide.none,
      ),
      HButtonVariant.danger => (
        Colors.transparent,
        AppColors.crimson,
        const BorderSide(color: AppColors.crimson),
      ),
      HButtonVariant.text => (
        Colors.transparent,
        AppColors.cobalt,
        BorderSide.none,
      ),
    };

    final style = AppTypography.body.copyWith(
      color: fg,
      fontWeight: FontWeight.w600,
    );

    return SizedBox(
      width: double.infinity,
      height: _height,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: variant == HButtonVariant.text ? null : bg,
          foregroundColor: fg,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadii.buttonAll,
            side: side,
          ),
          textStyle: style,
        ),
        child: Text(label),
      ),
    );
  }
}

/// SmallHButton — pastki menyu/rozliklar uchun qisqa tugma (balandligi 48).
class SmallHButton extends StatelessWidget {
  const SmallHButton({
    required this.label,
    required this.onPressed,
    this.variant = HButtonVariant.secondary,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final HButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (variant) {
      HButtonVariant.primary => (AppColors.cobalt, AppColors.white),
      HButtonVariant.secondary => (AppColors.lavender, AppColors.cobalt),
      HButtonVariant.danger || HButtonVariant.text => (
        Colors.transparent,
        AppColors.crimson,
      ),
    };

    return SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            backgroundColor: variant == HButtonVariant.text ? null : bg,
            foregroundColor: fg,
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadii.pill,
            ),
            textStyle: AppTypography.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Text(label),
        ),
      ),
    );
  }
}
