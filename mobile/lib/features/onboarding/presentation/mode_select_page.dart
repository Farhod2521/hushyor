// Rejim tanlash ekrani (HUSHYOR.md §13.7.3).
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:go_router/go_router.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/soft_background.dart';

class ModeSelectPage extends StatelessWidget {
  const ModeSelectPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SoftBackground(
          child: SafeArea(
            minimum: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: RoundBackButton(fallback: '/onboarding'),
                  ),
                  Expanded(
                    child: ListView(
                      clipBehavior: Clip.none,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xxl,
                      ),
                      children: [
                        Reveal(
                          child: Text(
                            'Kim uchun\nfoydalanasiz?',
                            style: AppTypography.h1
                                .copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Reveal(
                          order: 1,
                          child: Text(
                            'Ilova tanlovingizga moslashadi.',
                            style: AppTypography.body
                                .copyWith(color: AppColors.slate),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const Reveal(order: 2, child: _ChildCard()),
                        const SizedBox(height: AppSpacing.lg),
                        const Reveal(order: 3, child: _SelfCard()),
                      ],
                    ),
                  ),
                  HButton(
                    label: 'Davom etish',
                    trailingIcon: CupertinoIcons.arrow_right,
                    onPressed: () => context.push('/login'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tanlangan karta: ko'k, belgi va imkoniyatlar ro'yxati bilan.
class _ChildCard extends StatelessWidget {
  const _ChildCard();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: AppRadii.bentoAll,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4A86FF), AppColors.brandBlueDeep],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.brandBlue.withValues(alpha: 0.3),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: AppRadii.bentoAll,
          child: CustomPaint(
            painter: const _RingsPainter(),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          CupertinoIcons.person_2_fill,
                          size: 32,
                          color: AppColors.brandBlue,
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        CupertinoIcons.checkmark_circle_fill,
                        color: AppColors.white,
                        size: 30,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Farzandim uchun',
                    style: AppTypography.h2.copyWith(color: AppColors.white),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final t in [
                    'Ekran vaqti va ilova limitlari',
                    'Xavfli saytlardan himoya',
                    'Joylashuv va uyqu tartibi',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          const Icon(
                            CupertinoIcons.checkmark_alt,
                            size: 18,
                            color: AppColors.white,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              t,
                              style: AppTypography.bodySmall
                                  .copyWith(color: AppColors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelfCard extends StatelessWidget {
  const _SelfCard();

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Row(
        children: [
          const IconBadge(
            icon: CupertinoIcons.person_fill,
            tone: BadgeTone.violet,
            size: 52,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Men uchun', style: AppTypography.h3),
                Text(
                  'O‘zingizni cheklash',
                  style: AppTypography.bodySmall
                      .copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 6,
            ),
            decoration: const BoxDecoration(
              color: AppColors.periwinkle,
              borderRadius: AppRadii.pill,
            ),
            child: Text(
              'Tez kunda',
              style: AppTypography.caption.copyWith(
                color: AppColors.brandBlueDeep,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.96, size.height * 0.9);
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
        c,
        size.width * (0.16 + i * 0.13),
        Paint()..color = AppColors.white.withValues(alpha: 0.06),
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => false;
}
