// Tanishuv (HUSHYOR.md §13.7.2): surat va ilovaning uchta asosiy imkoniyati.
// Dizayn: rasmlar/kirish-dizayn.png.
import 'dart:async';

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

/// Splash ularni oldindan yuklaydi.
const welcomePhotos = [
  'assets/images/onb_home.webp',
  'assets/images/onb_school.webp',
  'assets/images/onb_request.webp',
];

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
      photo: welcomePhotos[0],
      card: const _LimitCard(),
      title: 'Ekran vaqti me’yorida bo‘ladi'.tr,
      text:
          'Ilovalarga kunlik limit qo‘ying, uyqu va dars vaqtini belgilang. '
                  'Qolgan vaqt oilaga qoladi.'
              .tr,
    ),
    _Slide(
      photo: welcomePhotos[1],
      card: const _PlaceCard(),
      title: 'Qayerdaligini bilib turasiz'.tr,
      text:
          'Farzandingiz maktabga yetib borganda yoki uydan chiqqanda '
                  'xabar olasiz.'
              .tr,
    ),
    _Slide(
      photo: welcomePhotos[2],
      card: const _RequestCard(),
      title: 'So‘rovlarga bir zumda javob'.tr,
      text:
          'Farzandingiz qo‘shimcha vaqt so‘raydi, siz esa bitta tugma bilan '
                  'ruxsat berasiz yoki rad etasiz.'
              .tr,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == welcomePhotos.length - 1) {
      unawaited(context.push('/login'));
      return;
    }
    unawaited(
      _controller.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.mist,
        body: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  PageView(
                    controller: _controller,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: _slides,
                  ),
                  Positioned(
                    top: top + AppSpacing.md,
                    left: AppSpacing.xl,
                    right: AppSpacing.xl,
                    child: IgnorePointer(
                      child: _Progress(
                        count: welcomePhotos.length,
                        active: _page,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  0,
                ),
                child: Column(
                  children: [
                    HButton(
                      label: _page == welcomePhotos.length - 1
                          ? 'Boshlash'.tr
                          : 'Davom etish'.tr,
                      trailingIcon: CupertinoIcons.arrow_right,
                      onPressed: _next,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    HButton(
                      label: 'Kirish'.tr,
                      variant: HButtonVariant.text,
                      compact: true,
                      onPressed: () => context.push('/login'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({
    required this.photo,
    required this.card,
    required this.title,
    required this.text,
  });

  final String photo;
  final Widget card;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            // Past ekranda matnga ko'proq joy kerak.
            height: box.maxHeight * (box.maxHeight < 560 ? 0.62 : 0.76),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  photo,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  excludeFromSemantics: true,
                ),
                // Tepada holat qatori o'qilsin, pastda surat fonga singsin.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, 0.22, 0.7, 1],
                      colors: [
                        const Color(0x8C000000),
                        const Color(0x00000000),
                        AppColors.mist.withValues(alpha: 0),
                        AppColors.mist,
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: _Floating(child: card),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.h1.copyWith(
                      fontSize: 28,
                      height: 1.18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    text,
                    style: AppTypography.body.copyWith(
                      fontSize: 16,
                      color: AppColors.slate,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Surat chetiga chiqib turgan namuna karta (bosilmaydi).
class _Floating extends StatelessWidget {
  const _Floating({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppRadii.cardAll,
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: const [
            BoxShadow(
              color: Color(0x290A1840),
              blurRadius: 28,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

TextStyle get _strong =>
    AppTypography.body.copyWith(fontSize: 16, fontWeight: FontWeight.w700);

class _LimitCard extends StatelessWidget {
  const _LimitCard();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const IconBadge(icon: CupertinoIcons.clock, size: 44),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bugungi ekran vaqti'.tr, style: AppTypography.caption),
                  Text(formatSample(2, 52), style: _strong),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Kunlik limit'.tr, style: AppTypography.caption),
                Text(trf('{0} soat', [4]), style: _strong),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ClipRRect(
          borderRadius: AppRadii.pill,
          child: LinearProgressIndicator(
            value: 0.72,
            minHeight: 7,
            color: AppColors.brandBlue,
            backgroundColor: AppColors.hairline,
          ),
        ),
      ],
    );
  }
}

String formatSample(int h, int m) => trf('{0} soat {1} daqiqa', [h, m]);

class _PlaceCard extends StatelessWidget {
  const _PlaceCard();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const IconBadge(icon: CupertinoIcons.location_solid, size: 44),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Maktabga keldi'.tr, style: _strong),
              Text('08:02', style: AppTypography.caption),
            ],
          ),
        ),
        Icon(
          CupertinoIcons.checkmark_circle_fill,
          color: AppColors.green,
          size: 26,
        ),
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard();

  @override
  Widget build(BuildContext context) {
    Widget button(String label, {required bool primary}) => Expanded(
      child: Container(
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? const Color(0xFF1E5BFF) : AppColors.periwinkle,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          maxLines: 1,
          style: AppTypography.bodySmall.copyWith(
            color: primary ? AppColors.onBrand : AppColors.onPeriwinkle,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const IconBadge(icon: CupertinoIcons.hourglass, size: 44),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Qo‘shimcha vaqt so‘rovi'.tr, style: _strong),
                  Text('YouTube · +30', style: AppTypography.caption),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            button('Rad etish'.tr, primary: false),
            const SizedBox(width: AppSpacing.sm),
            button('Ruxsat berish'.tr, primary: true),
          ],
        ),
      ],
    );
  }
}

/// Surat ustidagi bo'laklar: nechanchi sahifa.
class _Progress extends StatelessWidget {
  const _Progress({required this.count, required this.active});

  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: trf('{0}-sahifa, jami {1}', [active + 1, count]),
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: AppRadii.pill,
                  color: AppColors.onBrand.withValues(
                    alpha: i <= active ? 1 : 0.4,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
