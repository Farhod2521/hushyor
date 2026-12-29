// Farzand belgisi: ismning bosh harfi, rangi serverdagi avatar kalitidan
// (boy_1…boy_4, girl_1…girl_4) olinadi.
import 'package:flutter/widgets.dart';

import 'package:hushyor/core/widgets/icon_badge.dart';

const boyAvatars = ['boy_1', 'boy_2', 'boy_3', 'boy_4'];
const girlAvatars = ['girl_1', 'girl_2', 'girl_3', 'girl_4'];

bool isGirlAvatar(String key) => key.startsWith('girl');

/// 3D rasm (bosh sahifa va farzand sahifasida); kalit noma'lum bo'lsa null.
String? avatarAsset(String key) =>
    boyAvatars.contains(key) || girlAvatars.contains(key)
    ? 'assets/avatars/$key.png'
    : null;

BadgeTone? avatarTone(String key) => switch (key) {
  'boy_1' => BadgeTone.blue,
  'boy_2' || 'girl_4' => BadgeTone.cyan,
  'boy_3' || 'girl_2' => BadgeTone.violet,
  'boy_4' => BadgeTone.green,
  'girl_1' => BadgeTone.crimson,
  'girl_3' => BadgeTone.orange,
  _ => null,
};

class ChildAvatar extends StatelessWidget {
  const ChildAvatar({
    required this.avatar,
    required this.name,
    this.size = 48,
    this.tone = BadgeTone.blue,
    super.key,
  });

  final String avatar;
  final String name;
  final double size;

  /// Kalit noma'lum bo'lsa ishlatiladigan rang.
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) =>
      PersonAvatar(name: name, size: size, tone: avatarTone(avatar) ?? tone);
}
