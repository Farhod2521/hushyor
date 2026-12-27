// Joylar (HUSHYOR.md §13.7.15): Uy, Maktab... ro'yxati.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pushed_page.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/features/location/domain/location.dart';
import 'package:hushyor/features/location/presentation/hushyor_map.dart';
import 'package:hushyor/features/location/presentation/place_edit_page.dart';
import 'package:latlong2/latlong.dart';

class PlacesPage extends StatefulWidget {
  const PlacesPage({
    required this.childId,
    required this.repo,
    this.near,
    super.key,
  });

  final String childId;
  final LocationRepository repo;

  /// Yangi joy uchun xarita shu yerdan ochiladi (farzandning hozirgi joyi).
  final LatLng? near;

  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<PlacesPage> {
  List<Place>? _places;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final places = await widget.repo.places(widget.childId);
      if (!mounted) return;
      setState(() {
        _places = places;
        _failed = false;
      });
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _edit(Place place) async {
    final changed = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => PlaceEditPage(
          childId: widget.childId,
          repo: widget.repo,
          place: place,
        ),
      ),
    );
    if ((changed ?? false) && mounted) unawaited(_load());
  }

  static String _notifyLabel(Place p) =>
      switch ((p.notifyEnter, p.notifyExit)) {
        (true, true) => 'Kelganda va ketganda xabar'.tr,
        (true, false) => 'Kelganda xabar'.tr,
        (false, true) => 'Ketganda xabar'.tr,
        (false, false) => 'Xabar o‘chiq'.tr,
      };

  @override
  Widget build(BuildContext context) {
    final places = _places;
    return Scaffold(
      body: SoftBackground(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: pushedPadding(context),
          children: [
            BackBar(title: 'Joylar'.tr),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Uy yoki maktabni belgilang — farzandingiz kelganda yoki '
                      'ketganda Telegram bot orqali xabar olasiz.'
                  .tr,
              style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (places == null && _failed) ...[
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
            ] else if (places == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.huge),
                child: CupertinoActivityIndicator(radius: 14),
              )
            else ...[
              for (final p in places)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: BentoCard(
                    onTap: () => _edit(p),
                    child: Row(
                      children: [
                        IconBadge(
                          icon: placeLook(p.kind).$1,
                          tone: placeLook(p.kind).$2,
                          size: 46,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.h3,
                              ),
                              Text(
                                '${trf('{0} m', [p.radius])}'
                                '  ·  ${_notifyLabel(p)}',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.slate,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          CupertinoIcons.chevron_right,
                          size: 16,
                          color: AppColors.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              HButton(
                label: 'Joy qo‘shish'.tr,
                icon: CupertinoIcons.add,
                onPressed: () => _edit(
                  Place(
                    name: '',
                    kind: places.any((p) => p.kind == PlaceKind.home)
                        ? PlaceKind.school
                        : PlaceKind.home,
                    position: widget.near ?? tashkent,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
