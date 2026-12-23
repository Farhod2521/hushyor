// FloatingNavBar — pastdagi oq menyu: ikonka + nom, aktiv tab ko'k fonli.
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/pressable.dart';

class FloatingNavItem {
  const FloatingNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badge = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badge;
}

class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
    super.key,
  });

  final List<FloatingNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  static const double height = 58;
  static const _radius = BorderRadius.vertical(top: Radius.circular(26));

  /// Kontent menyu ostida qolib ketmasligi uchun pastki bo'shliq:
  /// menyu balandligi + tizim tugmalari zonasi.
  static double clearance(BuildContext context) =>
      height +
      AppSpacing.sm +
      MediaQuery.viewPaddingOf(context).bottom +
      AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    // Menyu ekran tagiga yopishadi: ostida bo'shliq va kontent ko'rinmaydi.
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: _radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x140F1A4A),
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          bottom > 0 ? bottom : AppSpacing.sm,
        ),
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              for (final (i, item) in items.indexed)
                Expanded(
                  child: _NavItem(
                    item: item,
                    active: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final FloatingNavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.brandBlue : AppColors.muted;
    return Pressable(
      onTap: onTap,
      scale: 0.9,
      selected: active,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: active
              ? AppColors.periwinkle
              : AppColors.white.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CountBadge(
              count: item.badge,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  active ? item.activeIcon : item.icon,
                  key: ValueKey(active),
                  size: 23,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              item.label,
              maxLines: 1,
              textScaler: TextScaler.noScaling,
              style: AppTypography.caption.copyWith(
                fontSize: 11.5,
                height: 1.3,
                color: color,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ikonka burchagidagi qizil sanoq belgisi.
class CountBadge extends StatelessWidget {
  const CountBadge({required this.count, required this.child, super.key});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (count > 0)
          Positioned(
            top: -6,
            left: 14,
            child: Container(
              constraints: const BoxConstraints(minWidth: 19),
              height: 19,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF02D3A),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.white, width: 1.5),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                textScaler: TextScaler.noScaling,
                style: AppTypography.caption.copyWith(
                  color: AppColors.onBrand,
                  fontSize: 11,
                  height: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
