// Ilova belgisidan asosiy rangni olish: plitka foni va chiziq shu rangda
// bo'ladi (Instagram — pushti, Telegram — havorang...).
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Belgining eng to'yingan (oq/qora/kulrang bo'lmagan) piksellari o'rtachasi.
/// Topilmasa null — plitka oq qoladi.
Future<Color?> iconAccent(String? iconBase64) async {
  if (iconBase64 == null || iconBase64.isEmpty) return null;
  final cached = _cache[iconBase64];
  if (cached != null || _cache.containsKey(iconBase64)) return cached;
  Color? result;
  try {
    final codec = await ui.instantiateImageCodec(
      base64Decode(iconBase64),
      targetWidth: 24,
      targetHeight: 24,
    );
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData();
    frame.image.dispose();
    if (data != null) result = _dominant(data);
  } on Object {
    result = null;
  }
  if (_cache.length > 200) _cache.clear();
  return _cache[iconBase64] = result;
}

final Map<String, Color?> _cache = {};

/// Belgida eng ko'p uchraydigan rang tusi (12 ta guruh), o'sha guruh
/// piksellarining o'rtachasi. Ko'p rangli belgilarda (Chrome) aralash
/// loyqa rang chiqmasligi uchun o'rtacha butun belgi bo'yicha olinmaydi.
Color? _dominant(ByteData rgba) {
  const buckets = 12;
  final weight = List<double>.filled(buckets, 0);
  final r = List<double>.filled(buckets, 0);
  final g = List<double>.filled(buckets, 0);
  final b = List<double>.filled(buckets, 0);
  for (var i = 0; i + 3 < rgba.lengthInBytes; i += 4) {
    if (rgba.getUint8(i + 3) < 200) continue;
    final pr = rgba.getUint8(i);
    final pg = rgba.getUint8(i + 1);
    final pb = rgba.getUint8(i + 2);
    final hsl = HSLColor.fromColor(Color.fromARGB(255, pr, pg, pb));
    // Oq fon, qora chiziq va kulranglar hisobga olinmaydi.
    if (hsl.saturation < 0.3 || hsl.lightness < 0.15 || hsl.lightness > 0.88) {
      continue;
    }
    final k = (hsl.hue / 360 * buckets).floor() % buckets;
    final w = hsl.saturation;
    weight[k] += w;
    r[k] += pr * w;
    g[k] += pg * w;
    b[k] += pb * w;
  }
  var best = 0;
  for (var k = 1; k < buckets; k++) {
    if (weight[k] > weight[best]) best = k;
  }
  final w = weight[best];
  if (w < 6) return null;
  final avg = Color.fromARGB(
    255,
    (r[best] / w).round(),
    (g[best] / w).round(),
    (b[best] / w).round(),
  );
  // Matn va chiziq o'qilishi uchun juda och ranglar to'qlashtiriladi.
  final hsl = HSLColor.fromColor(avg);
  return hsl
      .withLightness(hsl.lightness.clamp(0.32, 0.5))
      .withSaturation(hsl.saturation.clamp(0.5, 0.9))
      .toColor();
}

/// Belgi rangini kutib, builder'ga beradi (null — rang yo'q).
class IconAccentBuilder extends StatefulWidget {
  const IconAccentBuilder({
    required this.iconBase64,
    required this.builder,
    super.key,
  });

  final String? iconBase64;
  final Widget Function(BuildContext context, Color? accent) builder;

  @override
  State<IconAccentBuilder> createState() => _IconAccentBuilderState();
}

class _IconAccentBuilderState extends State<IconAccentBuilder> {
  Color? _accent;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(IconAccentBuilder old) {
    super.didUpdateWidget(old);
    if (old.iconBase64 != widget.iconBase64) _load();
  }

  void _load() {
    final icon = widget.iconBase64;
    iconAccent(icon).then((c) {
      if (mounted && widget.iconBase64 == icon) setState(() => _accent = c);
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _accent);
}
