// AppIcon — mashhur ilovalar belgisi. Haqiqiy ikonkalar farzand telefonidan
// kelguncha (§10) kodda chiziladi, notanish ilovaga bosh harf qo'yiladi.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';

class AppIcon extends StatelessWidget {
  const AppIcon({required this.name, this.size = 38, super.key});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.26);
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
            color: AppColors.white,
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
              color: AppColors.white,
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
              color: AppColors.white,
              size: size * 0.5,
            ),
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
      ..color = AppColors.white;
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
        Paint()..color = AppColors.white,
      );
  }

  @override
  bool shouldRepaint(_CameraPainter old) => false;
}
