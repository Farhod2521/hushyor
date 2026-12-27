// Signallar ro'yxati (HUSHYOR.md §13.7.9). Ochilganda hammasi o'qilgan
// bo'ladi, lekin yangilari shu safar belgi bilan ajralib turadi.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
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
import 'package:hushyor/features/alerts/alerts_api.dart';

enum _Filter { all, important, location, apps }

class AlertsPage extends StatefulWidget {
  const AlertsPage({required this.repo, super.key});

  final AlertsRepository repo;

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  List<ParentAlert>? _items;
  String? _cursor;
  bool _failed = false;
  bool _more = false;
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final page = await widget.repo.list();
      if (!mounted) return;
      setState(() {
        _items = page.items;
        _cursor = page.nextCursor;
        _failed = false;
      });
      if (page.items.any((a) => !a.read)) await widget.repo.readAll();
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _loadMore() async {
    setState(() => _more = true);
    try {
      final page = await widget.repo.list(cursor: _cursor);
      if (!mounted) return;
      setState(() {
        _items = [...?_items, ...page.items];
        _cursor = page.nextCursor;
      });
    } on Object {
      // Tugma joyida qoladi, qayta bosish mumkin.
    } finally {
      if (mounted) setState(() => _more = false);
    }
  }

  bool _shown(ParentAlert a) => switch (_filter) {
    _Filter.all => true,
    _Filter.important => a.severity != AlertSeverity.info,
    _Filter.location => a.type.startsWith('place_'),
    _Filter.apps => a.type == 'limit_reached',
  };

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final shown = items?.where(_shown).toList() ?? const <ParentAlert>[];
    return Scaffold(
      body: SoftBackground(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: pushedPadding(context),
            children: [
              BackBar(title: 'Signallar'.tr),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  children: [
                    for (final (f, label) in [
                      (_Filter.all, 'Barchasi'.tr),
                      (_Filter.important, 'Muhim'.tr),
                      (_Filter.location, 'Joylashuv'.tr),
                      (_Filter.apps, 'Ilovalar'.tr),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: Pressable(
                          onTap: () => setState(() => _filter = f),
                          selected: _filter == f,
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: _filter == f
                                  ? AppColors.brandBlue
                                  : AppColors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              label,
                              style: AppTypography.bodySmall.copyWith(
                                color: _filter == f
                                    ? AppColors.onBrand
                                    : AppColors.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (items == null && _failed) ...[
                Text(
                  'Ma’lumot yuklanmadi'.tr,
                  textAlign: TextAlign.center,
                  style: AppTypography.body,
                ),
                const SizedBox(height: AppSpacing.md),
                HButton(
                  label: 'Qayta urinish'.tr,
                  variant: HButtonVariant.secondary,
                  onPressed: _load,
                ),
              ] else if (items == null)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.huge),
                  child: CupertinoActivityIndicator(radius: 14),
                )
              else if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.huge),
                  child: Text(
                    'Hozircha signal yo‘q'.tr,
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(color: AppColors.muted),
                  ),
                ),
              for (final (i, a) in shown.indexed) ...[
                // Kunlar bo'yicha guruh.
                if (i == 0 || tashkentDay(a.at) != tashkentDay(shown[i - 1].at))
                  Padding(
                    padding: EdgeInsets.only(
                      top: i == 0 ? 0 : AppSpacing.md,
                      bottom: AppSpacing.sm,
                    ),
                    child: Text(
                      _dayLabel(tashkentDay(a.at)),
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.slate,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _AlertCard(alert: a),
                ),
              ],
              if (_cursor != null)
                HButton(
                  label: 'Yana ko‘rsatish'.tr,
                  variant: HButtonVariant.text,
                  loading: _more,
                  onPressed: _loadMore,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String _dayLabel(DateTime day) {
  final days = tashkentToday().difference(day).inDays;
  return switch (days) {
    0 => 'Bugun'.tr,
    1 => 'Kecha'.tr,
    _ => formatDayShort(day),
  };
}

/// Signalning belgisi, sarlavhasi va izohi.
(IconData, BadgeTone, String, String?) alertLook(ParentAlert a) {
  final place = a.payload['place'];
  return switch (a.type) {
    'place_enter' => (
      CupertinoIcons.location_solid,
      BadgeTone.green,
      trf('{0} yetib keldi: {1}', [a.childName, place]),
      null,
    ),
    'place_exit' => (
      CupertinoIcons.arrow_right_circle_fill,
      BadgeTone.cyan,
      trf('{0} chiqib ketdi: {1}', [a.childName, place]),
      null,
    ),
    'limit_reached' => (
      CupertinoIcons.hourglass,
      BadgeTone.orange,
      trf('{0}: {1} limiti tugadi', [a.childName, a.payload['label']]),
      null,
    ),
    'device_offline' => (
      CupertinoIcons.wifi_slash,
      BadgeTone.orange,
      trf('{0} telefoni bilan aloqa uzildi', [a.childName]),
      'Telefon o‘chgan, internetsiz qolgan yoki ilova to‘xtatilgan bo‘lishi '
              'mumkin.'
          .tr,
    ),
    'protection_disabled' => (
      CupertinoIcons.exclamationmark_shield_fill,
      BadgeTone.crimson,
      trf('{0} telefonida himoya o‘chirildi: {1}', [
        a.childName,
        switch (a.payload['component']) {
          'accessibility' => 'ilovalarni bloklash'.tr,
          'usage' => 'foydalanish statistikasi'.tr,
          _ => 'joylashuv'.tr,
        },
      ]),
      'Farzand telefonida Hushyor’ni ochib, qayta yoqing.'.tr,
    ),
    // Server yangi tur qo'shgan, ilova hali eski.
    _ => (CupertinoIcons.bell_fill, BadgeTone.blue, a.childName, null),
  };
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.alert});

  final ParentAlert alert;

  @override
  Widget build(BuildContext context) {
    final (icon, tone, title, text) = alertLook(alert);
    return BentoCard(
      // Shoshilinch signal ro'yxatda darhol ajralib tursin.
      border: alert.severity == AlertSeverity.urgent
          ? AppColors.crimson.withValues(alpha: 0.45)
          : null,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon: icon, tone: tone),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: alert.read ? FontWeight.w500 : FontWeight.w700,
                  ),
                ),
                if (text != null)
                  Text(
                    text,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.slate,
                    ),
                  ),
                Text(formatClock(alert.at), style: AppTypography.caption),
              ],
            ),
          ),
          if (!alert.read)
            Container(
              width: 9,
              height: 9,
              margin: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(
                color: AppColors.brandBlue,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
