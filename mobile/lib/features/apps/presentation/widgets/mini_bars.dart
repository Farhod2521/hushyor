// MiniBars — soatlar bo'yicha ixcham ustunlar; eng faol soat ajratiladi.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';

class MiniBars extends StatelessWidget {
  const MiniBars({
    required this.hours,
    required this.color,
    required this.peakColor,
    required this.labelColor,
    this.height = 64,
    super.key,
  });

  final List<HourUsage> hours;
  final Color color;
  final Color peakColor;
  final Color labelColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (hours.isEmpty) return SizedBox(height: height + 18);
    final peak = math.max(1, hours.map((h) => h.total).reduce(math.max));
    final peakIndex = hours.indexWhere((h) => h.total == peak);
    return TweenAnimationBuilder<double>(
      key: ObjectKey(hours),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, h) in hours.indexed)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.5),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: math.max(4, height * h.total / peak * t),
                      decoration: BoxDecoration(
                        color: i == peakIndex ? peakColor : color,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 5),
                    SizedBox(
                      height: 13,
                      child: i.isEven
                          ? FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                h.hour.toString().padLeft(2, '0'),
                                style: AppTypography.caption.copyWith(
                                  fontSize: 10.5,
                                  height: 1.2,
                                  color: labelColor,
                                  fontWeight: i == peakIndex
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
