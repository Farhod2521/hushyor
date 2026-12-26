// Ichki sahifalar uchun umumiy qismlar: orqaga tugmali sarlavha va chetlar.
import 'package:flutter/cupertino.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/pressable.dart';

class BackBar extends StatelessWidget {
  const BackBar({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Pressable(
          onTap: () => Navigator.of(context).maybePop(),
          scale: 0.9,
          semanticLabel: 'Orqaga'.tr,
          child: const SizedBox.square(
            dimension: 44,
            child: Icon(CupertinoIcons.chevron_left, size: 26),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.h2.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

EdgeInsets pushedPadding(BuildContext context) => EdgeInsets.fromLTRB(
  AppSpacing.lg,
  MediaQuery.viewPaddingOf(context).top + AppSpacing.sm,
  AppSpacing.lg,
  MediaQuery.viewPaddingOf(context).bottom + AppSpacing.xl,
);
