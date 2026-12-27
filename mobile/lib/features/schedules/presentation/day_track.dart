// DayTrack — 24 soatlik chiziq: qaysi soatlarda ilovalar yopiq.
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/features/schedules/domain/schedule.dart';

int minutesOfDay(String hhmm) {
  final p = hhmm.split(':').map(int.parse);
  return p.first * 60 + p.last;
}

Color scheduleColor(ScheduleKind kind) => switch (kind) {
  ScheduleKind.sleep => AppColors.chartSocial,
  ScheduleKind.school => AppColors.chartGames,
  ScheduleKind.family => AppColors.chartVideo,
  ScheduleKind.custom => AppColors.chartOther,
};

class DayTrack extends StatelessWidget {
  const DayTrack({
    required this.schedules,
    this.day,
    this.height = 14,
    super.key,
  });

  final List<Schedule> schedules;

  /// Hafta kuni (0 — dushanba). null — kunga qaramay to'liq ko'rinadi.
  final int? day;
  final double height;

  /// Shu kunga tushgan bo'laklar. Yarim tundan o'tgan vaqtning davomi
  /// ertasi kunga tegishli.
  List<(int, int, Color)> _spans() {
    final d = day;
    return [
      for (final s in schedules)
        if ((minutesOfDay(s.start), minutesOfDay(s.end)) case (
          final from,
          final to,
        )) ...[
          if (to > from) ...[
            if (d == null || s.onDay(d)) (from, to, scheduleColor(s.kind)),
          ] else ...[
            if (to > 0 && (d == null || s.onDay((d + 6) % 7)))
              (0, to, scheduleColor(s.kind)),
            if (d == null || s.onDay(d)) (from, 1440, scheduleColor(s.kind)),
          ],
        ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => ClipRRect(
        borderRadius: BorderRadius.circular(height * 0.36),
        child: Container(
          height: height,
          color: AppColors.hairline,
          child: Stack(
            children: [
              for (final (a, b, color) in _spans())
                Positioned(
                  left: box.maxWidth * a / 1440,
                  width: box.maxWidth * (b - a) / 1440,
                  top: 0,
                  bottom: 0,
                  child: ColoredBox(color: color),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class DayTrackHours extends StatelessWidget {
  const DayTrackHours({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final h in ['00', '06', '12', '18', '24'])
            Flexible(
              child: Text(
                h,
                maxLines: 1,
                style: AppTypography.caption.copyWith(fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
