// HSegmented — bir nechta ko'rinishdan birini tanlash (davr, bo'lim, filtr).
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/shadows.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/pressable.dart';

class HSegmented<T> extends StatelessWidget {
  const HSegmented({
    required this.items,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.segment,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (value, label) in items)
            Expanded(
              child: Pressable(
                onTap: value == selected ? null : () => onSelected(value),
                selected: value == selected,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: value == selected
                        ? AppColors.segmentOn
                        : AppColors.white.withValues(alpha: 0),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: value == selected ? AppShadows.card : null,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: AppTypography.bodySmall.copyWith(
                        color: value == selected
                            ? AppColors.ink
                            : AppColors.slate,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
