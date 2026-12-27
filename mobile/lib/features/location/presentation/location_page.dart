// Joylashuv (HUSHYOR.md §13.7.13): xaritada farzandning hozirgi joyi.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/shadows.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/child_avatar.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/features/location/domain/location.dart';
import 'package:hushyor/features/location/presentation/history_page.dart';
import 'package:hushyor/features/location/presentation/hushyor_map.dart';
import 'package:hushyor/features/location/presentation/places_page.dart';

class LocationPage extends StatefulWidget {
  const LocationPage({
    required this.childId,
    required this.childName,
    required this.avatar,
    required this.repo,
    super.key,
  });

  final String childId;
  final String childName;
  final String avatar;
  final LocationRepository repo;

  @override
  State<LocationPage> createState() => _LocationPageState();
}

class _LocationPageState extends State<LocationPage> {
  static const _refreshEvery = Duration(seconds: 30);

  final _map = MapController();
  bool _mapReady = false;
  ChildLocation? _now;
  List<Place> _places = const [];
  bool _failed = false;
  bool _loading = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    _timer = Timer.periodic(_refreshEvery, (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _map.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final (now, places) = await (
        widget.repo.latest(widget.childId),
        widget.repo.places(widget.childId),
      ).wait;
      if (!mounted) return;
      // Birinchi nuqta kelganda xarita unga suriladi, keyin ota-ona o'zi
      // suradi.
      final first = _now?.point == null && now.point != null;
      setState(() {
        _now = now;
        _places = places;
        _failed = false;
      });
      if (first) _center();
    } on Object {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _center() {
    final at = _now?.point?.position;
    if (at != null && _mapReady) _map.move(at, 16);
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final point = _now?.point;
    final insets = MediaQuery.viewPaddingOf(context);
    return Scaffold(
      backgroundColor: AppColors.mist,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                HushyorMap(
                  controller: _map,
                  options: MapOptions(
                    initialCenter: point?.position ?? tashkent,
                    initialZoom: point == null ? 11 : 16,
                    maxZoom: 19,
                    minZoom: 4,
                    interactionOptions: mapInteraction,
                    onMapReady: () {
                      _mapReady = true;
                      _center();
                    },
                  ),
                  layers: [
                    ...placeLayers(_places, child: point?.position),
                    if (point != null) ...[
                      if (point.accuracy case final a? when a > 20)
                        CircleLayer(
                          circles: [
                            CircleMarker(
                              point: point.position,
                              radius: a,
                              useRadiusInMeter: true,
                              color: AppColors.coral.withValues(alpha: 0.12),
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: point.position,
                            width: 60,
                            height: 60,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.coral,
                                boxShadow: AppShadows.card,
                              ),
                              child: DecoratedBox(
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.paper,
                                ),
                                child: ChildAvatar(
                                  avatar: widget.avatar,
                                  name: widget.childName,
                                  size: 54,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                Positioned(
                  left: AppSpacing.lg,
                  top: insets.top + AppSpacing.sm,
                  child: _RoundButton(
                    icon: CupertinoIcons.chevron_left,
                    label: 'Orqaga'.tr,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                ),
                if (point != null)
                  Positioned(
                    right: AppSpacing.lg,
                    bottom: AppSpacing.xxxl,
                    child: _RoundButton(
                      icon: CupertinoIcons.location_fill,
                      label: 'Farzandni ko‘rsatish'.tr,
                      onTap: _center,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              insets.bottom + AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StatusCard(
                  name: widget.childName,
                  now: _now,
                  failed: _failed,
                  loading: _loading,
                  onRefresh: _load,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: HButton(
                        label: 'Tarix'.tr,
                        icon: CupertinoIcons.clock,
                        onPressed: () => _open(
                          HistoryPage(
                            childId: widget.childId,
                            repo: widget.repo,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: HButton(
                        label: 'Joylar'.tr,
                        icon: CupertinoIcons.placemark,
                        variant: HButtonVariant.secondary,
                        onPressed: () => _open(
                          PlacesPage(
                            childId: widget.childId,
                            repo: widget.repo,
                            near: point?.position,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.name,
    required this.now,
    required this.failed,
    required this.loading,
    required this.onRefresh,
  });

  final String name;
  final ChildLocation? now;
  final bool failed;
  final bool loading;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final n = now;
    final point = n?.point;
    final since = n?.placeSince;
    final ago = point == null
        ? null
        : formatAgo(DateTime.now().difference(point.at).inMinutes);
    final battery = n?.battery;
    final title = switch (n) {
      null => failed ? 'Ma’lumot yuklanmadi'.tr : 'Yuklanmoqda…'.tr,
      ChildLocation(paired: false) => 'Telefon ulanmagan'.tr,
      ChildLocation(point: null) => 'Hali joylashuv kelmagan'.tr,
      ChildLocation(placeName: final p?) => trf('{0}: {1}', [name, p]),
      _ => trf('{0}: belgilangan joylardan tashqarida', [name]),
    };
    return BentoCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.h3),
                if (ago != null)
                  Text(
                    [ago, if (battery != null) '🔋 $battery%'].join('  ·  '),
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.slate,
                    ),
                  ),
                if (since != null && n?.placeName != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.mint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      trf('{0} dan beri shu yerda', [formatClock(since)]),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.mintText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (n != null && n.paired && !n.permission) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Farzand telefonida joylashuvga ruxsat yo‘q. Unda '
                            'Hushyor’ni oching va “Joylashuvni yoqish”ni '
                            'bosing.'
                        .tr,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.crimson,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox.square(
            dimension: 40,
            child: loading
                ? const CupertinoActivityIndicator()
                : Pressable(
                    onTap: onRefresh,
                    semanticLabel: 'Yangilash'.tr,
                    child: Icon(
                      CupertinoIcons.refresh,
                      color: AppColors.brandBlue,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.white,
          shape: BoxShape.circle,
          boxShadow: AppShadows.card,
        ),
        child: Icon(icon, color: AppColors.ink, size: 22),
      ),
    );
  }
}
