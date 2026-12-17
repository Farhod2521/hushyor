// ChildAvatarSwitcher — yumaloq avatarlar, rangli doira, aktivida ink halqa,
// oxirida "+" (HUSHYOR.md §13.4).
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';

class AvatarItem {
  const AvatarItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
  });

  final String id;
  final String name;
  final String emoji;
  final Color color;
}

class ChildAvatarSwitcher extends StatelessWidget {
  const ChildAvatarSwitcher({
    required this.items,
    required this.selectedId,
    required this.onSelected,
    this.onAdd,
    super.key,
  });

  final List<AvatarItem> items;
  final String? selectedId;
  final ValueChanged<String> onSelected;
  final VoidCallback? onAdd;

  static const double _size = 56;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _size + 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final item in items)
            _Avatar(
              item: item,
              active: item.id == selectedId,
              onTap: () => onSelected(item.id),
            ),
          if (onAdd != null) _AddButton(onTap: onAdd!),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final AvatarItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.md),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: ChildAvatarSwitcher._size,
              height: ChildAvatarSwitcher._size,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: active ? AppColors.ink : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: item.color,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(item.emoji, style: const TextStyle(fontSize: 24)),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              item.name,
              style: AppTypography.caption.copyWith(
                color: active ? AppColors.ink : AppColors.muted,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Container(
            width: ChildAvatarSwitcher._size,
            height: ChildAvatarSwitcher._size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.white,
              border: Border.all(color: AppColors.border, width: 1.5),
            ),
            child: const Icon(Icons.add_rounded, color: AppColors.cobalt),
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text("Qo'shish", style: AppTypography.caption),
        ],
      ),
    );
  }
}
