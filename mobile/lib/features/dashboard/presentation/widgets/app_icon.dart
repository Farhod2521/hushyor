// AppIcon — ilova belgisi. Farzand telefonidan kelgan haqiqiy PNG bo'lsa,
// o'sha ko'rsatiladi; aks holda mashhur ilovalar kodda chiziladi,
// notanish ilovaga bosh harf qo'yiladi.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';

class AppIcon extends StatelessWidget {
  const AppIcon({
    required this.name,
    this.size = 38,
    this.iconBase64,
    super.key,
  });

  final String name;
  final double size;
  final String? iconBase64;

  /// Bir xil ikonkani har chizishda qayta dekodlamaslik uchun.
  static final Map<String, Uint8List> _cache = {};

  static Uint8List? _decode(String data) {
    final hit = _cache[data];
    if (hit != null) return hit;
    try {
      if (_cache.length > 300) _cache.clear();
      return _cache[data] = base64Decode(data);
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.26);
    final png = iconBase64 == null ? null : _decode(iconBase64!);
    if (png != null) {
      return Image.memory(
        png,
        width: size,
        height: size,
        gaplessPlayback: true,
      );
    }
    switch (name.toLowerCase()) {
      case 'instagram':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: [
                Color(0xFFFEC053),
                Color(0xFFF2203E),
                Color(0xFFB729A8),
                Color(0xFF5342D6),
              ],
              stops: [0, 0.4, 0.7, 1],
            ),
          ),
          child: const CustomPaint(painter: _CameraPainter()),
        );
      case 'youtube':
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.onBrand,
            borderRadius: radius,
            border: Border.all(color: AppColors.hairline),
          ),
          child: Container(
            width: size * 0.7,
            height: size * 0.49,
            decoration: BoxDecoration(
              color: const Color(0xFFFF0000),
              borderRadius: BorderRadius.circular(size * 0.14),
            ),
            child: Icon(
              Icons.play_arrow_rounded,
              color: AppColors.onBrand,
              size: size * 0.42,
            ),
          ),
        );
      case 'telegram':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: BadgeTone.telegram.gradient,
          ),
          child: Padding(
            padding: EdgeInsets.only(right: size * 0.05),
            child: Icon(
              CupertinoIcons.paperplane_fill,
              color: AppColors.onBrand,
              size: size * 0.5,
            ),
          ),
        );
      case 'tiktok':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFF111111),
            borderRadius: radius,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.translate(
                offset: Offset(-size * 0.03, -size * 0.02),
                child: Icon(
                  Icons.music_note_rounded,
                  color: const Color(0xFF25F4EE),
                  size: size * 0.62,
                ),
              ),
              Transform.translate(
                offset: Offset(size * 0.03, size * 0.02),
                child: Icon(
                  Icons.music_note_rounded,
                  color: const Color(0xFFFE2C55),
                  size: size * 0.62,
                ),
              ),
              Icon(
                Icons.music_note_rounded,
                color: AppColors.onBrand,
                size: size * 0.62,
              ),
            ],
          ),
        );
      case 'whatsapp':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF5FFC7B), Color(0xFF28B53F)],
            ),
          ),
          child: Icon(
            CupertinoIcons.phone_fill,
            color: AppColors.onBrand,
            size: size * 0.5,
          ),
        );
      default:
        return PersonAvatar(
          name: name,
          size: size,
          circle: false,
          tone: PersonAvatar.toneAt(name.length),
        );
    }
  }
}

class _CameraPainter extends CustomPainter {
  const _CameraPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = size.center(Offset.zero);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.07
      ..color = AppColors.onBrand;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: s * 0.58, height: s * 0.58),
          Radius.circular(s * 0.17),
        ),
        line,
      )
      ..drawCircle(c, s * 0.135, line)
      ..drawCircle(
        c + Offset(s * 0.165, -s * 0.165),
        s * 0.038,
        Paint()..color = AppColors.onBrand,
      );
  }

  @override
  bool shouldRepaint(_CameraPainter old) => false;
}
