// "Kun tartibi" (HUSHYOR.md §13.7.11): uyqu, dars, oila va boshqa vaqtlar.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pushed_page.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/features/apps/domain/app_rule.dart';
import 'package:hushyor/features/schedules/domain/schedule.dart';
import 'package:hushyor/features/schedules/presentation/day_track.dart';
import 'package:hushyor/features/schedules/presentation/schedule_edit_page.dart';
import 'package:hushyor/features/schedules/presentation/schedules_cubit.dart';

(IconData, BadgeTone) scheduleLook(ScheduleKind kind) => switch (kind) {
  ScheduleKind.sleep => (CupertinoIcons.moon_stars_fill, BadgeTone.violet),
  ScheduleKind.school => (CupertinoIcons.book_fill, BadgeTone.green),
  ScheduleKind.family => (CupertinoIcons.house_fill, BadgeTone.orange),
  ScheduleKind.custom => (CupertinoIcons.clock_fill, BadgeTone.blue),
};

const weekdayLabels = ['Du', 'Se', 'Ch', 'Pa', 'Ju', 'Sh', 'Ya'];

/// "Har kuni" yoki "Du, Se, Ch".
String daysLabel(int days) => days == Schedule.everyDay
    ? 'Har kuni'.tr
    : [
        for (final (i, d) in weekdayLabels.indexed)
          if (days & (1 << i) != 0) d.tr,
      ].join(', ');

class SchedulesPage extends StatelessWidget {
  const SchedulesPage({
    required this.childId,
    required this.repo,
    this.apps = const [],
    super.key,
  });

  final String childId;
  final SchedulesRepository repo;

  /// Farzand telefonidagi ilovalar: "ruxsat etilgan ilovalar" tanlovi uchun.
  final List<AppRule> apps;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SchedulesCubit(repo, childId)..load(),
      child: Scaffold(
        body: SoftBackground(
          child: BlocBuilder<SchedulesCubit, SchedulesState>(
            builder: (context, state) => ListView(
              physics: const BouncingScrollPhysics(),
              padding: pushedPadding(context),
              children: [
                BackBar(title: 'Kun tartibi'.tr),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Bu vaqtlarda ilovalar ochilmaydi. Qo‘ng‘iroq, SMS va '
                          'budilnik doim ishlaydi.'
                      .tr,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.slate,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ...switch (state) {
                  SchedulesLoading() => const [
                    Padding(
                      padding: EdgeInsets.all(AppSpacing.huge),
                      child: CupertinoActivityIndicator(radius: 14),
                    ),
                  ],
                  SchedulesError() => [
                    Text(
                      'Ma’lumot yuklanmadi'.tr,
                      textAlign: TextAlign.center,
                      style: AppTypography.body,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    HButton(
                      label: 'Qayta urinish'.tr,
                      variant: HButtonVariant.secondary,
                      onPressed: context.read<SchedulesCubit>().load,
                    ),
                  ],
                  SchedulesLoaded() => [
                    for (final s in state.visible) ...[
                      _ScheduleCard(
                        // Andoza va saqlangan nusxa bitta kartada qoladi.
                        key: ValueKey(s.id ?? s.kind),
                        schedule: s,
                        onTap: () => _edit(context, s),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    HButton(
                      label: 'Yangi vaqt'.tr,
                      icon: CupertinoIcons.add,
                      variant: HButtonVariant.secondary,
                      onPressed: () => _edit(
                        context,
                        const Schedule(
                          kind: ScheduleKind.custom,
                          title: '',
                          start: '15:00',
                          end: '16:00',
                        ),
                      ),
                    ),
                    if (state.visible.any((s) => s.enabled)) ...[
                      const SizedBox(height: AppSpacing.md),
                      _WeekCard(
                        schedules: [
                          for (final s in state.visible)
                            if (s.enabled) s,
                        ],
                      ),
                    ],
                  ],
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _edit(BuildContext context, Schedule s) {
    final cubit = context.read<SchedulesCubit>();
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider.value(
            value: cubit,
            child: ScheduleEditPage(schedule: s, apps: apps),
          ),
        ),
      ),
    );
  }
}

/// Butun hafta bir qarashda: har kunda qaysi soatlar yopiq.
class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.schedules});

  final List<Schedule> schedules;

  @override
  Widget build(BuildContext context) {
    const labelWidth = 34.0;
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Hafta ko‘rinishi'.tr,
            style: AppTypography.h3.copyWith(fontSize: 17),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final (i, d) in weekdayLabels.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: labelWidth,
                    child: Text(
                      d.tr,
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: DayTrack(schedules: schedules, day: i),
                  ),
                ],
              ),
            ),
          const Padding(
            padding: EdgeInsets.only(left: labelWidth),
            child: DayTrackHours(),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            children: [
              for (final s in schedules)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: scheduleColor(s.kind),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatefulWidget {
  const _ScheduleCard({required this.schedule, required this.onTap, super.key});

  final Schedule schedule;
  final VoidCallback onTap;

  @override
  State<_ScheduleCard> createState() => _ScheduleCardState();
}

class _ScheduleCardState extends State<_ScheduleCard> {
  /// Saqlanayotgan qiymat; null — so'rov ketmayapti.
  bool? _pending;

  Future<void> _toggle({required bool on}) async {
    final cubit = context.read<SchedulesCubit>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _pending = on);
    final ok = await cubit.save(widget.schedule.copyWith(enabled: on));
    if (mounted) setState(() => _pending = null);
    if (!ok) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('O‘zgarishni saqlab bo‘lmadi'.tr)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.schedule;
    final (icon, tone) = scheduleLook(s.kind);
    return BentoCard(
      onTap: widget.onTap,
      child: Row(
        children: [
          IconBadge(icon: icon, tone: tone, size: 46),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.h3,
                ),
                Text(
                  '${s.start} – ${s.end}',
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  daysLabel(s.days),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(color: AppColors.slate),
                ),
              ],
            ),
          ),
          CupertinoSwitch(
            value: _pending ?? s.enabled,
            activeTrackColor: AppColors.brandBlue,
            onChanged: _pending != null ? null : (v) => _toggle(on: v),
          ),
        ],
      ),
    );
  }
}
