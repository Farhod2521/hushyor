// Farzand telefoni: hozirgi cheklov (qulf, uyqu, dars) va "Ko'proq vaqt
// so'rash" (HUSHYOR.md §13.8.4).
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:hushyor/core/guard/guard.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/features/apps/presentation/apps_page.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';

class RestrictionCard extends StatelessWidget {
  const RestrictionCard({required this.restriction, super.key});

  final GuardRestriction restriction;

  @override
  Widget build(BuildContext context) {
    final r = restriction;
    final until = formatClock(r.until);
    return BentoCard(
      child: Row(
        children: [
          IconBadge(
            icon: switch (r.kind) {
              'lock' => CupertinoIcons.lock_fill,
              'sleep' => CupertinoIcons.moon_stars_fill,
              _ => CupertinoIcons.clock_fill,
            },
            tone: r.isLock ? BadgeTone.crimson : BadgeTone.violet,
            size: 46,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.isLock
                      ? 'Telefon qulflangan'.tr
                      : r.title ?? 'Kun tartibi'.tr,
                  style: AppTypography.h3,
                ),
                Text(
                  trf('Ilovalar {0} da ochiladi', [until]),
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.slate,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Limitli ilovalarda qolgan vaqt, bugungi so'rovlar va so'rash tugmasi.
/// Cheklov bo'lmasa hech narsa ko'rinmaydi.
class MoreTimeCard extends StatefulWidget {
  const MoreTimeCard({
    required this.apps,
    required this.requests,
    required this.scheduleActive,
    required this.onSent,
    super.key,
  });

  final List<TodayApp> apps;
  final List<GuardTimeRequest> requests;

  /// Hozir uyqu, dars kabi vaqt: limitsiz ilova uchun ham so'rash mumkin.
  final bool scheduleActive;
  final Future<void> Function() onSent;

  @override
  State<MoreTimeCard> createState() => _MoreTimeCardState();
}

class _MoreTimeCardState extends State<MoreTimeCard> {
  static const _guard = Guard();

  /// "Barcha ilovalar" tanlovi (paket nomi emas).
  static const _all = '';
  bool _busy = false;

  List<TodayApp> get _limited => [
    for (final a in widget.apps)
      if (a.ruleMode == 'limited' && a.ruleLimitMinutes != null) a,
  ];

  Future<void> _ask() async {
    final messenger = ScaffoldMessenger.of(context);
    final choices = widget.scheduleActive
        ? widget.apps.where((a) => a.ruleMode != 'blocked').take(12)
        : _limited;
    final package = await showOptionsSheet<String>(
      context,
      title: 'Qaysi ilova uchun?'.tr,
      options: [
        SheetOption(
          value: _all,
          label: 'Barcha ilovalar'.tr,
          leading: const IconBadge(
            icon: CupertinoIcons.square_grid_2x2_fill,
            size: 32,
          ),
        ),
        for (final a in choices)
          SheetOption(
            value: a.packageName,
            label: a.label,
            leading: AppIcon(name: a.label, iconBase64: a.iconBase64, size: 32),
          ),
      ],
    );
    if (package == null || !mounted) return;
    final minutes = await showOptionsSheet<int>(
      context,
      title: 'Qancha vaqt kerak?'.tr,
      options: [
        for (final m in const [15, 30, 60])
          SheetOption(value: m, label: formatMinutesLong(m)),
      ],
    );
    if (minutes == null || !mounted) return;
    setState(() => _busy = true);
    String text;
    try {
      await _guard.requestExtraTime(
        packageName: package == _all ? null : package,
        minutes: minutes,
      );
      text = 'So‘rov ota-onangizga yuborildi'.tr;
      await widget.onSent();
    } on PlatformException {
      text = 'So‘rov yuborilmadi. Internetni tekshiring.'.tr;
    }
    if (mounted) setState(() => _busy = false);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final limited = _limited;
    if (limited.isEmpty && !widget.scheduleActive && widget.requests.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: BentoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (limited.isNotEmpty) ...[
              Text('Bugun qolgan vaqting'.tr, style: AppTypography.h3),
              for (final a in limited)
                _Line(
                  leading: AppIcon(
                    name: a.label,
                    iconBase64: a.iconBase64,
                    size: 32,
                  ),
                  label: a.label,
                  value: _left(a),
                ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (widget.requests.isNotEmpty) ...[
              Text('So‘rovlarim'.tr, style: AppTypography.h3),
              for (final r in widget.requests.take(5))
                _Line(
                  leading: Icon(CupertinoIcons.timer, color: AppColors.slate),
                  label:
                      '${r.label ?? 'Barcha ilovalar'.tr} · '
                      '+${formatMinutes(r.approvedMinutes ?? r.minutes)}',
                  value: switch (r.status) {
                    'approved' => 'Ruxsat berildi'.tr,
                    'rejected' => 'Rad etildi'.tr,
                    'expired' => 'Javob kelmadi'.tr,
                    _ => 'Kutilmoqda'.tr,
                  },
                ),
              const SizedBox(height: AppSpacing.sm),
            ],
            HButton(
              label: 'Ko‘proq vaqt so‘rash'.tr,
              icon: CupertinoIcons.timer,
              variant: HButtonVariant.secondary,
              loading: _busy,
              onPressed: _ask,
            ),
          ],
        ),
      ),
    );
  }

  static String _left(TodayApp a) {
    final left = a.ruleLimitMinutes! - a.seconds ~/ 60;
    return left <= 0 ? 'Vaqt tugadi'.tr : formatMinutes(left);
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.leading,
    required this.label,
    required this.value,
  });

  final Widget leading;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          leading,
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(color: AppColors.ink),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            value,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.brandBlue,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
