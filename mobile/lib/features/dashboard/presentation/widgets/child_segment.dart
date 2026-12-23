// ChildSegment — farzandlar orasida almashish (iOS segmented control).
import 'package:flutter/cupertino.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';

class ChildSegment extends StatelessWidget {
  const ChildSegment({
    required this.children,
    required this.selectedId,
    required this.onSelected,
    required this.onAdd,
    super.key,
  });

  final List<ChildProfile> children;
  final String selectedId;
  final ValueChanged<String> onSelected;
  final VoidCallback onAdd;

  static const double _height = 56;
  static const double _addWidth = 60;

  @override
  Widget build(BuildContext context) {
    final index = children.indexWhere((c) => c.id == selectedId);
    return Container(
      height: _height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.segment,
        borderRadius: BorderRadius.circular(_height / 2.4),
      ),
      child: Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                // Uchtagacha teng bo'linadi, ko'p bo'lsa yonga suriladi.
                final w = children.length <= 3
                    ? box.maxWidth / children.length
                    : box.maxWidth / 2.6;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: w * children.length,
                    child: Stack(
                      children: [
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          left: w * index,
                          width: w,
                          top: 0,
                          bottom: 0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x1A1E3A8A),
                                  blurRadius: 10,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (final (i, c) in children.indexed)
                              SizedBox(
                                width: w,
                                child: Pressable(
                                  onTap: () => onSelected(c.id),
                                  selected: i == index,
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.sm,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          PersonAvatar(
                                            name: c.name,
                                            size: 30,
                                            circle: false,
                                            tone: PersonAvatar.toneAt(i),
                                          ),
                                          const SizedBox(width: 10),
                                          Flexible(
                                            child: Text(
                                              c.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.body
                                                  .copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Container(width: 1, height: 26, color: AppColors.divider),
          SizedBox(
            width: _addWidth,
            height: _height,
            child: Pressable(
              onTap: onAdd,
              scale: 0.88,
              semanticLabel: 'Farzand qo‘shish'.tr,
              child: const Icon(CupertinoIcons.add, size: 24),
            ),
          ),
        ],
      ),
    );
  }
}
