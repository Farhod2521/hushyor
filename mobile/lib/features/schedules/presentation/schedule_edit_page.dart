// Kun tartibini tahrirlash: nom, vaqt, kunlar, ruxsat etilgan ilovalar.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/pushed_page.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/features/apps/domain/app_rule.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';
import 'package:hushyor/features/schedules/domain/schedule.dart';
import 'package:hushyor/features/schedules/presentation/day_track.dart';
import 'package:hushyor/features/schedules/presentation/schedules_cubit.dart';
import 'package:hushyor/features/schedules/presentation/schedules_page.dart';

class ScheduleEditPage extends StatefulWidget {
  const ScheduleEditPage({
    required this.schedule,
    this.apps = const [],
    super.key,
  });

  final Schedule schedule;
  final List<AppRule> apps;

  @override
  State<ScheduleEditPage> createState() => _ScheduleEditPageState();
}

class _ScheduleEditPageState extends State<ScheduleEditPage> {
  late Schedule _s = widget.schedule;
  late final _title = TextEditingController(text: widget.schedule.title);
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  String? get _problem {
    if (_title.text.trim().isEmpty) return 'Nomini yozing'.tr;
    if (_s.days == 0) return 'Kamida bitta kunni tanlang'.tr;
    if (_s.start == _s.end) return 'Boshlanish va tugash vaqti bir xil'.tr;
    return null;
  }

  Future<void> _pickTime({required bool start}) async {
    final parts = (start ? _s.start : _s.end).split(':').map(int.parse);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: parts.first, minute: parts.last),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    String two(int n) => n.toString().padLeft(2, '0');
    final value = '${two(picked.hour)}:${two(picked.minute)}';
    setState(
      () => _s = start ? _s.copyWith(start: value) : _s.copyWith(end: value),
    );
  }

  Future<void> _run(Future<bool> Function(SchedulesCubit) action) async {
    final cubit = context.read<SchedulesCubit>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final ok = await action(cubit);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('O‘zgarishni saqlab bo‘lmadi'.tr)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final problem = _problem;
    final overnight = _s.end.compareTo(_s.start) < 0;
    return Scaffold(
      body: SoftBackground(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: pushedPadding(context),
                children: [
                  BackBar(
                    title: widget.schedule.title.isEmpty
                        ? 'Yangi vaqt'.tr
                        : widget.schedule.title,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _DayStrip(schedule: _s),
                  const SizedBox(height: AppSpacing.md),
                  BentoCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: CupertinoTextField.borderless(
                      controller: _title,
                      maxLength: 64,
                      placeholder: 'Nomi, masalan: To‘garak'.tr,
                      style: AppTypography.body.copyWith(color: AppColors.ink),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _TimeCard(
                          label: 'Boshlanishi'.tr,
                          value: _s.start,
                          onTap: () => _pickTime(start: true),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _TimeCard(
                          label: overnight
                              ? 'Tugashi (ertasiga)'.tr
                              : 'Tugashi'.tr,
                          value: _s.end,
                          onTap: () => _pickTime(start: false),
                        ),
                      ),
                    ],
                  ),
                  SectionLabel('Kunlar'.tr),
                  Row(
                    children: [
                      for (final (i, d) in weekdayLabels.indexed) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: _DayChip(
                            label: d.tr,
                            selected: _s.onDay(i),
                            onTap: () => setState(
                              () => _s = _s.copyWith(days: _s.days ^ (1 << i)),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (widget.apps.isNotEmpty) ...[
                    SectionLabel('Bu vaqtda ruxsat etilgan ilovalar'.tr),
                    BentoCard(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: Column(
                        children: [
                          for (final a in widget.apps)
                            _AppCheckRow(
                              app: a,
                              checked: _s.allowedPackages.contains(
                                a.packageName,
                              ),
                              onTap: () => setState(() {
                                final next = [..._s.allowedPackages];
                                if (!next.remove(a.packageName)) {
                                  next.add(a.packageName);
                                }
                                _s = _s.copyWith(allowedPackages: next);
                              }),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  const _AlwaysOpen(),
                  if (_s.id != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    HButton(
                      label: 'O‘chirib tashlash'.tr,
                      variant: HButtonVariant.text,
                      onPressed: _busy ? null : () => _run((c) => c.delete(_s)),
                    ),
                  ],
                ],
              ),
            ),
            SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  0,
                ),
                child: Column(
                  children: [
                    if (problem != null) ...[
                      Text(
                        problem,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.crimson,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    HButton(
                      label: 'Saqlash'.tr,
                      loading: _busy,
                      onPressed: problem != null
                          ? null
                          : () => _run(
                              (c) => c.save(
                                // Tahrirlab saqlangan vaqt darhol yoqiladi.
                                _s.copyWith(
                                  title: _title.text.trim(),
                                  enabled: true,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sutkaning qaysi qismi yopiq: 24 soatlik chiziq, davomiyligi va kunlari.
class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.schedule});

  final Schedule schedule;

  @override
  Widget build(BuildContext context) {
    final from = minutesOfDay(schedule.start);
    final to = minutesOfDay(schedule.end);
    final length = (to - from) % 1440;
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            formatMinutesLong(length),
            style: AppTypography.h2.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(daysLabel(schedule.days), style: AppTypography.caption),
          const SizedBox(height: AppSpacing.lg),
          DayTrack(schedules: [schedule], height: 28),
          const SizedBox(height: 6),
          const DayTrackHours(),
        ],
      ),
    );
  }
}

/// Bu vaqtda ham ishlaydigan narsalar.
class _AlwaysOpen extends StatelessWidget {
  const _AlwaysOpen();

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Doim ochiq qoladi'.tr,
            style: AppTypography.h3.copyWith(fontSize: 17),
          ),
          for (final (icon, label) in [
            (CupertinoIcons.phone, 'Qo‘ng‘iroqlar'.tr),
            (CupertinoIcons.chat_bubble, 'SMS xabarlar'.tr),
            (CupertinoIcons.alarm, 'Budilnik'.tr),
          ])
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Row(
                children: [
                  IconBadge(icon: icon),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(label, style: AppTypography.bodySmall)),
                  Icon(
                    CupertinoIcons.checkmark_circle_fill,
                    color: AppColors.green,
                    size: 22,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TimeCard extends StatelessWidget {
  const _TimeCard({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: AppTypography.h1),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      selected: selected,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.brandBlue : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.brandBlue : AppColors.hairline,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: selected ? AppColors.onBrand : AppColors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _AppCheckRow extends StatelessWidget {
  const _AppCheckRow({
    required this.app,
    required this.checked,
    required this.onTap,
  });

  final AppRule app;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      selected: checked,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            AppIcon(name: app.name, iconBase64: app.iconBase64, size: 34),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                app.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(color: AppColors.ink),
              ),
            ),
            Icon(
              checked
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.circle,
              color: checked ? AppColors.brandBlue : AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}
