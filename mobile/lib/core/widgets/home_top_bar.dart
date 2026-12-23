// HomeTopBar — tab sahifalari tepasidagi qator: logo, signallar, avatar.
import 'package:flutter/cupertino.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/widgets/floating_nav_bar.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';

class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    required this.name,
    required this.alerts,
    required this.onBell,
    required this.onAvatar,
    super.key,
  });

  final String? name;
  final int alerts;
  final VoidCallback onBell;
  final VoidCallback onAvatar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        children: [
          const BrandMark(),
          const Spacer(),
          Pressable(
            onTap: onBell,
            scale: 0.88,
            semanticLabel: alerts > 0
                ? trf('Signallar, {0} ta yangi', [alerts])
                : 'Signallar'.tr,
            child: SizedBox.square(
              dimension: 44,
              child: Center(
                child: CountBadge(
                  count: alerts,
                  child: const Icon(CupertinoIcons.bell, size: 25),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Pressable(
            onTap: onAvatar,
            scale: 0.92,
            semanticLabel: 'Sozlamalar'.tr,
            child: PersonAvatar(name: name, size: 40),
          ),
        ],
      ),
    );
  }
}
