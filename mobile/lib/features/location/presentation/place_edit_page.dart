// Joy qo'shish va tahrirlash: xarita suriladi, belgi doim markazda turadi.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/h_sheet.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/pushed_page.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/features/location/domain/location.dart';
import 'package:hushyor/features/location/presentation/hushyor_map.dart';
import 'package:latlong2/latlong.dart';

/// Saqlansa yoki o'chirilsa `true` bilan yopiladi.
class PlaceEditPage extends StatefulWidget {
  const PlaceEditPage({
    required this.childId,
    required this.repo,
    required this.place,
    super.key,
  });

  final String childId;
  final LocationRepository repo;
  final Place place;

  @override
  State<PlaceEditPage> createState() => _PlaceEditPageState();
}

class _PlaceEditPageState extends State<PlaceEditPage> {
  late final _name = TextEditingController(text: widget.place.name);
  late PlaceKind _kind = widget.place.kind;
  late LatLng _position = widget.place.position;
  late int _radius = widget.place.radius;
  late bool _enter = widget.place.notifyEnter;
  late bool _exit = widget.place.notifyExit;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
      navigator.pop(true);
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('O‘zgarishni saqlab bo‘lmadi'.tr)),
        );
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() => _run(() {
    final name = _name.text.trim();
    return widget.repo.savePlace(
      widget.childId,
      Place(
        id: widget.place.id,
        // Nom yozilmasa, turining nomi: "Uy", "Maktab".
        name: name.isEmpty ? placeLook(_kind).$3 : name,
        kind: _kind,
        position: _position,
        radius: _radius,
        notifyEnter: _enter,
        notifyExit: _exit,
      ),
    );
  });

  Future<void> _delete() async {
    final ok = await showHSheet(
      context,
      icon: CupertinoIcons.trash_fill,
      tone: BadgeTone.crimson,
      title: 'Joy o‘chirilsinmi?'.tr,
      text: 'Bu joy haqida xabar kelmay qoladi.'.tr,
      actionLabel: 'O‘chirib tashlash'.tr,
      actionVariant: HButtonVariant.danger,
      cancelLabel: 'Bekor qilish'.tr,
    );
    if (ok && mounted) {
      await _run(
        () => widget.repo.deletePlace(widget.childId, widget.place.id!),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.place.id == null;
    return Scaffold(
      body: SoftBackground(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: pushedPadding(context),
          children: [
            BackBar(title: isNew ? 'Yangi joy'.tr : widget.place.name),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BentoCard.radius,
              child: SizedBox(
                height: 280,
                child: Stack(
                  children: [
                    HushyorMap(
                      options: MapOptions(
                        initialCenter: _position,
                        initialZoom: 15,
                        maxZoom: 19,
                        minZoom: 4,
                        interactionOptions: mapInteraction,
                        onPositionChanged: (camera, _) =>
                            setState(() => _position = camera.center),
                      ),
                      layers: [
                        CircleLayer(circles: [placeCircle(_position, _radius)]),
                      ],
                    ),
                    IgnorePointer(
                      child: Center(
                        child: IconBadge(
                          icon: placeLook(_kind).$1,
                          tone: placeLook(_kind).$2,
                          size: 34,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Xaritani suring — joy belgining ostida bo‘lsin'.tr,
              textAlign: TextAlign.center,
              style: AppTypography.caption,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                for (final (i, k) in PlaceKind.values.indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Pressable(
                      onTap: () => setState(() => _kind = k),
                      selected: _kind == k,
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _kind == k
                              ? AppColors.brandBlue
                              : AppColors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          placeLook(k).$3,
                          style: AppTypography.bodySmall.copyWith(
                            color: _kind == k
                                ? AppColors.onBrand
                                : AppColors.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            BentoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CupertinoTextField.borderless(
                    controller: _name,
                    maxLength: 64,
                    placeholder: placeLook(_kind).$3,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    style: AppTypography.h3,
                  ),
                  Divider(color: AppColors.hairline),
                  Text(
                    trf('Radius: {0} m', [_radius]),
                    style: AppTypography.body,
                  ),
                  Slider(
                    value: _radius.toDouble(),
                    min: Place.minRadius.toDouble(),
                    max: Place.maxRadius.toDouble(),
                    divisions: (Place.maxRadius - Place.minRadius) ~/ 50,
                    activeColor: AppColors.brandBlue,
                    onChanged: (v) => setState(() => _radius = v.round()),
                  ),
                  _Toggle(
                    label: 'Kelganda xabar berish'.tr,
                    value: _enter,
                    onChanged: (v) => setState(() => _enter = v),
                  ),
                  _Toggle(
                    label: 'Ketganda xabar berish'.tr,
                    value: _exit,
                    onChanged: (v) => setState(() => _exit = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            HButton(label: 'Saqlash'.tr, loading: _busy, onPressed: _save),
            if (!isNew)
              HButton(
                label: 'O‘chirib tashlash'.tr,
                variant: HButtonVariant.text,
                onPressed: _busy ? null : _delete,
              ),
          ],
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTypography.body)),
          CupertinoSwitch(
            value: value,
            activeTrackColor: AppColors.brandBlue,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
