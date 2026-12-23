// HSheet — iOS uslubidagi pastki varaq: tutqich, belgi, sarlavha, amallar.
import 'package:flutter/material.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';

/// Tasdiqlansa true qaytaradi. [cancelLabel] null bo'lsa bitta tugma chiqadi.
Future<bool> showHSheet(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String text,
  required String actionLabel,
  BadgeTone tone = BadgeTone.blue,
  HButtonVariant actionVariant = HButtonVariant.primary,
  String? cancelLabel,
}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    elevation: 0,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.ink.withValues(alpha: 0.4),
    builder: (ctx) => SafeArea(
      minimum: const EdgeInsets.all(AppSpacing.md),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(36),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xxl,
          AppSpacing.md,
          AppSpacing.xxl,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.segment,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            IconBadge(icon: icon, tone: tone, size: 72),
            const SizedBox(height: AppSpacing.xl),
            Text(title, textAlign: TextAlign.center, style: AppTypography.h2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: AppColors.slate),
            ),
            const SizedBox(height: AppSpacing.xxl),
            HButton(
              label: actionLabel,
              variant: actionVariant,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            if (cancelLabel != null) ...[
              const SizedBox(height: AppSpacing.xs),
              HButton(
                label: cancelLabel,
                variant: HButtonVariant.text,
                onPressed: () => Navigator.pop(ctx, false),
              ),
            ],
          ],
        ),
      ),
    ),
  );
  return ok ?? false;
}

/// Hali tayyor bo'lmagan bo'lim haqida qisqa ma'lumot.
Future<void> showSoonSheet(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String text,
  BadgeTone tone = BadgeTone.blue,
}) => showHSheet(
  context,
  icon: icon,
  tone: tone,
  title: title,
  text: trf('{0}\nBu bo‘lim tez kunda ochiladi.', [text]),
  actionLabel: 'Tushunarli'.tr,
  actionVariant: HButtonVariant.secondary,
);
