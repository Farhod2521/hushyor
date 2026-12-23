// Farzand avatari: tanlangan 3D rasm (boy_1…boy_4, girl_1…girl_4).
// Rasm bo'lmasa, ismning bosh harfi bilan rangli doira.
import 'package:flutter/material.dart';

import 'package:hushyor/core/widgets/icon_badge.dart';

/// Ilovadagi avatarlar: o'g'il bolalar va qizlar.
const boyAvatars = ['boy_1', 'boy_2', 'boy_3', 'boy_4'];
const girlAvatars = ['girl_1', 'girl_2', 'girl_3', 'girl_4'];

bool isGirlAvatar(String key) => key.startsWith('girl');

String? avatarAsset(String key) =>
    boyAvatars.contains(key) || girlAvatars.contains(key)
    ? 'assets/avatars/$key.png'
    : null;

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

  /// Rasm bo'lmaganda bosh harf doirasining rangi.
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final asset = avatarAsset(avatar);
    if (asset == null) return PersonAvatar(name: name, size: size, tone: tone);
    final girl = isGirlAvatar(avatar);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: girl
              ? const [Color(0xFFFFEEF4), Color(0xFFFFD6E4)]
              : const [Color(0xFFEAF1FF), Color(0xFFCFDDFF)],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.only(top: size * 0.1),
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          cacheWidth: (size * 3).round(),
        ),
      ),
    );
  }
}
