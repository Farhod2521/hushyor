// CategoryBar — ekran vaqti turlari bitta chiziqda, limitga nisbatan.
import 'package:flutter/material.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';

/// Turlar tartibi, nomi va rangi hamma ekranda bir xil.
List<(String, Color, int)> usageCategories({
  required int social,
  required int games,
  required int video,
  required int other,
}) => [
  ('Ijtimoiy tarmoq'.tr, AppColors.chartSocial, social),
  ('O‘yinlar'.tr, AppColors.chartGames, games),
  ('Video'.tr, AppColors.chartVideo, video),
  ('Boshqa'.tr, AppColors.chartOther, other),
];

class CategoryBar extends StatelessWidget {
  const CategoryBar({
    required this.parts,
    required this.total,
    this.height = 10,
    super.key,
  });

  final List<(String, Color, int)> parts;

  /// To'la chiziq necha daqiqa; ishlatilgani ko'p bo'lsa, chiziq to'ladi.
  final int total;
  final double height;

  @override
  Widget build(BuildContext context) {
    final used = parts.fold(0, (n, p) => n + p.$3);
    final rest = total - used;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: ColoredBox(
          color: AppColors.hairline,
          child: Row(
            children: [
              for (final (_, color, minutes) in parts)
                if (minutes > 0)
                  Expanded(
                    flex: minutes,
                    child: Container(
                      margin: const EdgeInsets.only(right: 2),
                      color: color,
                    ),
                  ),
              if (rest > 0) Spacer(flex: rest),
            ],
          ),
        ),
      ),
    );
  }
}

/// Turlar ro'yxati: rang, nom, vaqt, ulushi va chizig'i. Nol turlar yo'q.
class CategoryShares extends StatelessWidget {
  const CategoryShares({required this.parts, super.key});

  final List<(String, Color, int)> parts;

  @override
  Widget build(BuildContext context) {
    final total = parts.fold(0, (n, p) => n + p.$3);
    final shown = [
      for (final p in parts)
        if (p.$3 > 0) p,
    ];
    return Column(
      children: [
        for (final (i, (label, color, minutes)) in shown.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall,
                      ),
                    ),
                    Text(
                      formatMinutes(minutes),
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(
                      width: 46,
                      child: Text(
                        '${(minutes * 100 / total).round()}%',
                        textAlign: TextAlign.end,
                        style: AppTypography.caption,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: minutes / total,
                    minHeight: 5,
                    color: color,
                    backgroundColor: AppColors.hairline,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
