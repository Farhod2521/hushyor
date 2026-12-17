// Rejim tanlash ekrani (HUSHYOR.md §13.7.3).
import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/h_button.dart';

class ModeSelectPage extends StatelessWidget {
  const ModeSelectPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Kim uchun\nfoydalanasiz?', style: AppTypography.h1),
              const SizedBox(height: AppSpacing.xxxl),
              BentoCard(
                color: AppColors.cobalt,
                onTap: () => context.go('/login'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.child_care_outlined,
                        size: 40, color: AppColors.white),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Farzandim uchun',
                      style: AppTypography.h2.copyWith(color: AppColors.white),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Farzandingiz telefonini boshqaring',
                      style:
                          AppTypography.body.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Stack(
                children: [
                  BentoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.person_outline,
                            size: 40, color: AppColors.cobalt),
                        const SizedBox(height: AppSpacing.lg),
                        const Text('Men uchun', style: AppTypography.h2),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          "O'zingizni cheklash",
                          style: AppTypography.body
                              .copyWith(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: AppSpacing.lg,
                    right: AppSpacing.lg,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.coralSoft,
                        borderRadius: AppRadii.pill,
                      ),
                      child: const Text(
                        'Tez kunda',
                        style: AppTypography.caption,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              HButton(
                label: 'Orqaga',
                variant: HButtonVariant.text,
                onPressed: () => context.go('/onboarding'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
