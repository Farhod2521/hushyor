// Umumiy xarita: OpenStreetMap plitkalari, qorong'i mavzu va muallif yozuvi.
import 'package:flutter/cupertino.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/features/location/domain/location.dart';
import 'package:latlong2/latlong.dart';

/// Joylashuv hali kelmaganda xarita markazi.
const tashkent = LatLng(41.3111, 69.2797);

/// Foydalanuvchi ko'payganda boshqa server ulanadi: OSM'niki bepul va
/// yengil yuklama uchun (operations.osmfoundation.org/policies/tiles).
const _tileUrl = String.fromEnvironment(
  'MAP_TILE_URL',
  defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
);

class HushyorMap extends StatelessWidget {
  const HushyorMap({
    required this.options,
    required this.layers,
    this.controller,
    super.key,
  });

  /// Testlarda tarmoqqa chiqmaslik uchun o'chiriladi.
  @visibleForTesting
  static bool tilesEnabled = true;

  final MapOptions options;
  final List<Widget> layers;
  final MapController? controller;

  @override
  Widget build(BuildContext context) {
    final tiles = TileLayer(
      urlTemplate: _tileUrl,
      userAgentPackageName: 'uz.hushyor.app',
    );
    return FlutterMap(
      mapController: controller,
      options: options,
      children: [
        if (tilesEnabled)
          AppColors.isDark
              ? darkModeTilesContainerBuilder(context, tiles)
              : tiles,
        ...layers,
        Align(
          alignment: Alignment.bottomRight,
          child: Container(
            // Dumaloq burchakda kesilmasin.
            margin: const EdgeInsets.only(right: 20, bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            color: AppColors.white.withValues(alpha: 0.75),
            child: Text(
              '© OpenStreetMap',
              style: AppTypography.caption.copyWith(fontSize: 10),
            ),
          ),
        ),
      ],
    );
  }
}

const mapInteraction = InteractionOptions(
  // Aylantirish kerak emas: shimol doim tepada.
  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
);

(IconData, BadgeTone, String) placeLook(PlaceKind kind) => switch (kind) {
  PlaceKind.home => (CupertinoIcons.house_fill, BadgeTone.orange, 'Uy'.tr),
  PlaceKind.school => (CupertinoIcons.book_fill, BadgeTone.green, 'Maktab'.tr),
  PlaceKind.other => (
    CupertinoIcons.placemark_fill,
    BadgeTone.violet,
    'Boshqa'.tr,
  ),
};

CircleMarker placeCircle(LatLng at, int radius) => CircleMarker(
  point: at,
  radius: radius.toDouble(),
  useRadiusInMeter: true,
  color: AppColors.brandBlue.withValues(alpha: 0.12),
  borderColor: AppColors.brandBlue,
  borderStrokeWidth: 2,
);

/// Belgilangan joylar: doira va nomi.
/// [child] turgan joyning belgisi chizilmaydi: farzand belgisi ustiga tushadi.
List<Widget> placeLayers(List<Place> places, {LatLng? child}) => [
  CircleLayer(
    circles: [for (final p in places) placeCircle(p.position, p.radius)],
  ),
  MarkerLayer(
    markers: [
      for (final p in places)
        if (child == null || const Distance()(p.position, child) > 40)
          Marker(
            point: p.position,
            width: 120,
            height: 52,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconBadge(
                  icon: placeLook(p.kind).$1,
                  tone: placeLook(p.kind).$2,
                  size: 28,
                ),
                const SizedBox(height: 2),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
    ],
  ),
];
