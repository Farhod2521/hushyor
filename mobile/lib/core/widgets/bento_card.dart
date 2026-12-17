// BentoCard — rangli to'ldirilgan katta "bento" karta (HUSHYOR.md §13.4).
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/radii.dart';

class BentoCard extends StatelessWidget {
  const BentoCard({
    required this.child,
    this.color = const Color(0xFFE6E3FF),
    this.onTap,
    this.padding,
    super.key,
  });

  final Widget child;
  final Color color;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final Widget content = Padding(
      padding: padding ?? const EdgeInsets.all(20),
      child: child,
    );

    return Material(
      color: color,
      borderRadius: AppRadii.bentoAll,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : InkWell(onTap: onTap, child: content),
    );
  }
}
