// Joylashuv tarixi (HUSHYOR.md §13.7.14): kun treki va "Borgan joylari".
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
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
import 'package:hushyor/features/location/domain/location.dart';
import 'package:hushyor/features/location/presentation/hushyor_map.dart';
import 'package:hushyor/features/location/presentation/place_edit_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({required this.childId, required this.repo, super.key});

  final String childId;
  final LocationRepository repo;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  /// Server joylashuvni 30 kun saqlaydi.
  static const _days = 30;

  final _map = MapController();
  bool _mapReady = false;
  late DateTime _day = tashkentToday();
  List<TrackPoint>? _track;
  List<Visit> _visits = const [];
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final day = _day;
    setState(() {
      _track = null;
      _visits = const [];
      _failed = false;
    });
    try {
      final (track, visits) = await (
        widget.repo.track(widget.childId, day),
        widget.repo.visits(widget.childId, day),
      ).wait;
      // Shu orada boshqa kun tanlangan bo'lishi mumkin.
      if (!mounted || day != _day) return;
      setState(() {
        _track = track;
        _visits = visits;
      });
      _fit();
    } on Object {
      if (mounted && day == _day) setState(() => _failed = true);
    }
  }

  void _fit() {
    final points = [for (final p in _track ?? const <TrackPoint>[]) p.position];
    if (points.isEmpty || !_mapReady) return;
    _map.fitCamera(
      CameraFit.coordinates(
        coordinates: points,
        padding: const EdgeInsets.all(36),
        maxZoom: 16,
      ),
    );
  }

  Future<void> _savePlace(Visit v) async {
    final saved = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => PlaceEditPage(
          childId: widget.childId,
          repo: widget.repo,
          place: Place(name: '', kind: PlaceKind.other, position: v.position),
        ),
      ),
    );
    if ((saved ?? false) && mounted) unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final track = _track;
    return Scaffold(
      body: SoftBackground(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: pushedPadding(context),
          children: [
            BackBar(title: 'Joylashuv tarixi'.tr),
            const SizedBox(height: AppSpacing.md),
            _DayPicker(
              days: _days,
              selected: _day,
              onSelected: (d) {
                _day = d;
                unawaited(_load());
              },
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BentoCard.radius,
              child: SizedBox(
                height: 300,
                child: HushyorMap(
                  controller: _map,
                  options: MapOptions(
                    initialCenter: tashkent,
                    initialZoom: 11,
                    maxZoom: 19,
                    minZoom: 4,
                    interactionOptions: mapInteraction,
                    onMapReady: () {
                      _mapReady = true;
                      _fit();
                    },
                  ),
                  layers: [
                    if (track != null && track.isNotEmpty) ...[
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: [for (final p in track) p.position],
                            color: AppColors.brandBlue,
                            strokeWidth: 4,
                          ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          for (final (i, v) in _visits.indexed)
                            Marker(
                              point: v.position,
                              width: 26,
                              height: 26,
                              child: _Number(i + 1),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Borgan joylari'.tr, style: AppTypography.h3),
            const SizedBox(height: AppSpacing.sm),
            if (_failed) ...[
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
            ] else if (track == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xxxl),
                child: CupertinoActivityIndicator(radius: 14),
              )
            else if (_visits.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(
                  track.isEmpty
                      ? 'Bu kun uchun joylashuv yo‘q'.tr
                      : '10 daqiqadan ko‘p turgan joyi yo‘q'.tr,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              )
            else
              for (final (i, v) in _visits.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _VisitCard(
                    number: i + 1,
                    visit: v,
                    onTap: () => _map.move(v.position, 16),
                    onSave: v.placeName == null ? () => _savePlace(v) : null,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _DayPicker extends StatelessWidget {
  const _DayPicker({
    required this.days,
    required this.selected,
    required this.onSelected,
  });

  final int days;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final today = tashkentToday();
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: days,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, i) {
          final day = DateTime(today.year, today.month, today.day - i);
          final on = day == selected;
          return Pressable(
            onTap: on ? null : () => onSelected(day),
            selected: on,
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: on ? AppColors.brandBlue : AppColors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                switch (i) {
                  0 => 'Bugun'.tr,
                  1 => 'Kecha'.tr,
                  _ => formatDayShort(day),
                },
                style: AppTypography.bodySmall.copyWith(
                  color: on ? AppColors.onBrand : AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number(this.value);

  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.coral,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.onBrand, width: 2),
      ),
      child: Text(
        '$value',
        style: AppTypography.caption.copyWith(
          color: AppColors.onBrand,
          fontSize: 11,
          height: 1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({
    required this.number,
    required this.visit,
    required this.onTap,
    required this.onSave,
  });

  final int number;
  final Visit visit;
  final VoidCallback onTap;

  /// null — joy allaqachon saqlangan.
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final left = visit.leftAt;
    final kind = visit.placeKind;
    return BentoCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          _Number(number),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (kind != null) ...[
                      IconBadge(
                        icon: placeLook(kind).$1,
                        tone: placeLook(kind).$2,
                        size: 22,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        visit.placeName ?? 'Noma’lum joy'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  '${formatClock(visit.arrivedAt)} – '
                  '${left == null ? 'hozir'.tr : formatClock(left)}'
                  '  ·  ${formatMinutes(visit.minutes)}',
                  style: AppTypography.caption.copyWith(color: AppColors.slate),
                ),
              ],
            ),
          ),
          if (onSave != null)
            TextButton(onPressed: onSave, child: Text('Nom berish'.tr)),
        ],
      ),
    );
  }
}
