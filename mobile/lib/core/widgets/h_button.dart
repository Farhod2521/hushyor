// HButton — asosiy tugma komponenti (HUSHYOR.md §13.4).
//
// Variantlar: primary (ko'k gradient), secondary (periwinkle),
// danger (crimson), text (text-link).
import 'package:flutter/cupertino.dart' show CupertinoActivityIndicator;
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/shadows.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';

enum HButtonVariant { primary, secondary, danger, text }

class HButton extends StatelessWidget {
  const HButton({
    required this.label,
    required this.onPressed,
    this.variant = HButtonVariant.primary,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final HButtonVariant variant;
  final IconData? icon;
  final IconData? trailingIcon;

  /// So'rov ketayotganda: indikator ko'rinadi, tugma bosilmaydi.
  final bool loading;

  static const double _height = 58;

  @override
  Widget build(BuildContext context) {
    final (Color? bg, Color fg) = switch (variant) {
      HButtonVariant.primary => (null, AppColors.onBrand),
      HButtonVariant.secondary => (
        AppColors.periwinkle,
        AppColors.brandBlueDeep,
      ),
      HButtonVariant.danger => (AppColors.crimson, AppColors.onBrand),
      HButtonVariant.text => (null, AppColors.brandBlue),
    };
    final enabled = onPressed != null && !loading;
    final primary = variant == HButtonVariant.primary;

    return Opacity(
      opacity: onPressed == null ? 0.45 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadii.buttonAll,
          gradient: primary
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [const Color(0xFF3B72FF), AppColors.brandBlueDeep],
                )
              : null,
          boxShadow: primary && enabled ? AppShadows.brand : null,
        ),
        child: SizedBox(
          width: double.infinity,
          height: _height,
          child: TextButton(
            onPressed: enabled ? onPressed : null,
            style: TextButton.styleFrom(
              foregroundColor: fg,
              disabledForegroundColor: fg,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadii.buttonAll,
              ),
              textStyle: AppTypography.body.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            child: loading
                ? CupertinoActivityIndicator(color: fg)
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 20),
                        const SizedBox(width: AppSpacing.sm + 2),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (trailingIcon != null) ...[
                        const SizedBox(width: AppSpacing.sm + 2),
                        Icon(trailingIcon, size: 20),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
