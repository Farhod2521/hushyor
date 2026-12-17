// EmptyState — bo'sh holat ko'rinishi (HUSHYOR.md §12.4, §13.4).
//
// Illyustratsiya placeholderi: rangli doira ichida ikonka (§13.6).
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.text,
    this.icon = Icons.shield_outlined,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String text;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.lavender,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: AppColors.cobalt),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.cobalt,
                  foregroundColor: AppColors.white,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.pill,
                  ),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
