// HomeTopBar — bosh sahifa tepasi: logo yoki salom, signallar, avatar.
import 'package:flutter/cupertino.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/floating_nav_bar.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';

class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    required this.name,
    required this.alerts,
    required this.onAvatar,
    this.onBell,
    this.greet = false,
    this.onDark = false,
    super.key,
  });

  final String? name;
  final int alerts;

  /// null — qo'ng'iroqcha ko'rinmaydi (farzand telefonida signal yo'q).
  final VoidCallback? onBell;
  final VoidCallback onAvatar;

  /// Logo o'rnida salomlashish va ism.
  final bool greet;

  /// To'q ko'k panel ustida: matn va belgilar oq.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: greet
                ? _Greeting(name: name, onDark: onDark)
                : Align(
                    alignment: Alignment.centerLeft,
                    child: BrandMark(onDark: onDark),
                  ),
          ),
          if (onBell != null)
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
                    child: Icon(
                      CupertinoIcons.bell,
                      size: 25,
                      color: onDark ? AppColors.onBrand : null,
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(width: AppSpacing.sm),
          Pressable(
            onTap: onAvatar,
            scale: 0.92,
            semanticLabel: 'Sozlamalar'.tr,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: onDark ? AppColors.paper : null,
                shape: BoxShape.circle,
              ),
              child: PersonAvatar(name: name, size: 44, filled: !onDark),
            ),
          ),
        ],
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.name, required this.onDark});

  final String? name;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final first = name?.trim().split(' ').first ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Assalomu alaykum,'.tr,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodySmall.copyWith(
            color: onDark ? AppColors.onNavySoft : AppColors.slate,
          ),
        ),
        Text(
          first.isEmpty ? 'Xush kelibsiz!'.tr : first,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.h2.copyWith(
            color: onDark ? AppColors.onBrand : null,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
