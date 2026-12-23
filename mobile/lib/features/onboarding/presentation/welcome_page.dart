// Xush kelibsiz ekrani (rasmlar/2page.png, HUSHYOR.md §13.7.2).
// Suriladigan 4 sahifa: oila surati va ilovaning uchta asosiy imkoniyati.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:go_router/go_router.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/features/onboarding/presentation/feature_art.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final _controller = PageController();
  int _page = 0;

  static List<_Slide> get _slides => [
    _Slide(
      art: const _FamilyPhoto(),
      title: const _Headline(),
      text: 'Ekran vaqtini nazorat qiling va sog‘lom odatlarni shakllantiring.'
          .tr,
    ),
    _Slide(
      art: FeatureArt(
        icon: CupertinoIcons.hourglass,
        tone: BadgeTone.orange,
        chips: [
          FeatureChip('Instagram', '55 daq'.tr, CupertinoIcons.camera_fill),
          FeatureChip(
            'Kunlik limit'.tr,
            '3 soat'.tr,
            CupertinoIcons.timer_fill,
          ),
          FeatureChip('Uyqu vaqti'.tr, '22:00', CupertinoIcons.moon_fill),
        ],
      ),
      title: _PlainTitle('Ekran vaqti\nme’yorida bo‘ladi'.tr),
      text: 'Ilovalarga limit qo‘ying, uyqu va dars vaqtini belgilang.'.tr,
    ),
    _Slide(
      art: FeatureArt(
        icon: CupertinoIcons.location_solid,
        tone: BadgeTone.cyan,
        chips: [
          FeatureChip('Uydan chiqdi'.tr, '07:40', CupertinoIcons.house_fill),
          FeatureChip('Maktabga keldi'.tr, '08:02', CupertinoIcons.book_fill),
          FeatureChip('Hozir'.tr, 'Maktabda'.tr, CupertinoIcons.location_fill),
        ],
      ),
      title: _PlainTitle('Qayerdaligini\nbilib turasiz'.tr),
      text: 'Maktabga yetib borganda yoki uydan chiqqanda xabar olasiz.'.tr,
    ),
    _Slide(
      art: FeatureArt(
        icon: CupertinoIcons.checkmark_shield_fill,
        tone: BadgeTone.green,
        chips: [
          FeatureChip(
            'Qimor saytlari'.tr,
            'Bloklangan'.tr,
            CupertinoIcons.nosign,
          ),
          FeatureChip('18+ saytlar'.tr, 'Bloklangan'.tr, CupertinoIcons.globe),
          FeatureChip('Himoya'.tr, 'Faol'.tr, CupertinoIcons.lock_fill),
        ],
      ),
      title: _PlainTitle('Xavfli saytlardan\nhimoya'.tr),
      text: 'Qimor va kattalar uchun saytlar avtomatik bloklanadi.'.tr,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SoftBackground(
          child: SafeArea(
            minimum: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.lg),
                const BrandMark(size: 42),
                const SizedBox(height: AppSpacing.xl),
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: _slides,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                _PageDots(count: _slides.length, active: _page),
                const SizedBox(height: AppSpacing.xxl),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xxl,
                  ),
                  child: Column(
                    children: [
                      HButton(
                        label: 'Boshlash'.tr,
                        trailingIcon: CupertinoIcons.arrow_right,
                        onPressed: () => context.push('/login'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      HButton(
                        label: 'Hisobim bor'.tr,
                        variant: HButtonVariant.secondary,
                        onPressed: () => context.push('/login'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.art, required this.title, required this.text});

  final Widget art;
  final Widget title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        children: [
          Expanded(child: Reveal(child: art)),
          const SizedBox(height: AppSpacing.xxl),
          Reveal(order: 1, child: title),
          const SizedBox(height: AppSpacing.md),
          Reveal(
            order: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(color: AppColors.slate),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FamilyPhoto extends StatelessWidget {
  const _FamilyPhoto();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: AppRadii.bentoAll,
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlueDeep.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
        image: const DecorationImage(
          image: AssetImage('assets/images/onboarding_family.jpg'),
          fit: BoxFit.cover,
          alignment: Alignment(0, -0.2),
        ),
      ),
    );
  }
}

TextStyle get _titleStyle => AppTypography.h2.copyWith(
  fontSize: 27,
  height: 1.22,
  fontWeight: FontWeight.w800,
  letterSpacing: -0.8,
);

class _PlainTitle extends StatelessWidget {
  const _PlainTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, textAlign: TextAlign.center, style: _titleStyle);
}

/// "Telefon sizni emas — siz telefonni boshqaring", "siz" tagida chiziq.
class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      child: Text.rich(
        TextSpan(
          style: _titleStyle,
          children: [
            TextSpan(text: 'Telefon sizni emas —\n'.tr),
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: CustomPaint(
                foregroundPainter: const _UnderlinePainter(),
                child: Text('siz'.tr, style: _titleStyle),
              ),
            ),
            TextSpan(text: ' telefonni boshqaring'.tr),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _UnderlinePainter extends CustomPainter {
  const _UnderlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height + 2;
    canvas.drawPath(
      Path()
        ..moveTo(0, y)
        ..quadraticBezierTo(size.width * 0.5, y - 4, size.width, y),
      Paint()
        ..color = AppColors.brandBlue.withValues(alpha: 0.7)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_UnderlinePainter old) => false;
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.active});

  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: trf('{0}-sahifa, jami {1}', [active + 1, count]),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              width: i == active ? 26 : 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: AppRadii.pill,
                color: i == active ? AppColors.brandBlue : AppColors.divider,
              ),
            ),
        ],
      ),
    );
  }
}
