// Telegram orqali kirish ekrani (HUSHYOR.md §13.7.4, §9).
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/theme.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/empty_state.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/features/auth/data/auth_repository.dart';
import 'package:hushyor/features/auth/presentation/login_cubit.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LoginCubit(context.read<AuthRepository>()),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatelessWidget {
  const _LoginView();

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlay,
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
              child: BlocConsumer<LoginCubit, LoginState>(
                listener: (context, state) {
                  if (state is LoginSuccess) context.go('/home');
                },
                builder: (context, state) => Column(
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: RoundBackButton(fallback: '/onboarding'),
                    ),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          clipBehavior: Clip.none,
                          child: Column(
                            children: [
                              const Reveal(
                                child: OrbitArt(
                                  icon: CupertinoIcons.paperplane_fill,
                                  tone: BadgeTone.telegram,
                                  size: 200,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xxl),
                              Reveal(
                                order: 1,
                                child: Text(
                                  'Telegram orqali kiring'.tr,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.h1.copyWith(
                                    fontSize: 29,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Reveal(
                                order: 2,
                                child: Text(
                                  'Parol kerak emas, bir daqiqada tayyor.'.tr,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.slate,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xxl),
                              const Reveal(order: 3, child: _Steps()),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _Actions(state: state),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  static List<String> get _items => [
    'Telegram’da botimiz ochiladi'.tr,
    'Telefon raqamingizni yuborasiz'.tr,
    'Ilovaga qaytasiz, tayyor'.tr,
  ];

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        children: [
          for (final (i, t) in _items.indexed) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.only(left: 46),
                child: Divider(height: 1, color: AppColors.hairline),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.periwinkle,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: AppTypography.bodySmall.copyWith(
                        height: 1.2,
                        color: AppColors.brandBlueDeep,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Text(
                      t,
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.state});

  final LoginState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LoginCubit>();
    final s = state;
    Widget start(String label, {bool loading = false}) => HButton(
      label: label,
      icon: CupertinoIcons.paperplane_fill,
      loading: loading,
      onPressed: cubit.startLogin,
    );

    return switch (s) {
      LoginIdle() => start('Telegram orqali kirish'.tr),
      LoginStarting() => start('Telegram orqali kirish'.tr, loading: true),
      LoginWaiting() => Column(
        children: [
          _Note(
            icon: CupertinoActivityIndicator(color: AppColors.brandBlue),
            text: 'Telegram’da tasdiqlashingizni kutyapmiz…'.tr,
          ),
          const SizedBox(height: AppSpacing.md),
          HButton(
            label: 'Telegram’ni qayta ochish'.tr,
            variant: HButtonVariant.secondary,
            onPressed: () => cubit.openBot(s.botUrl),
          ),
        ],
      ),
      LoginExpired() => Column(
        children: [
          _Note(
            icon: Icon(
              CupertinoIcons.clock_fill,
              color: AppColors.chartVideo,
              size: 20,
            ),
            text: 'Havola muddati tugadi. Yangisini oching.'.tr,
          ),
          const SizedBox(height: AppSpacing.md),
          start('Qayta urinish'.tr),
        ],
      ),
      LoginFailure(:final code, :final detail) => Column(
        children: [
          _Note(
            icon: Icon(
              CupertinoIcons.exclamationmark_circle_fill,
              color: AppColors.crimson,
              size: 20,
            ),
            text: code == 'NETWORK_ERROR'
                ? 'Serverga ulanib bo‘lmadi. Internetni tekshiring.'.tr
                : 'Kirib bo‘lmadi. Qayta urinib ko‘ring.'.tr,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${context.read<ApiClient>().dio.options.baseUrl}\n'
            '$code ${detail ?? ''}',
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(fontSize: 11),
          ),
          const SizedBox(height: AppSpacing.md),
          start('Qayta urinish'.tr),
        ],
      ),
      LoginSuccess() => _Note(
        icon: Icon(
          CupertinoIcons.checkmark_circle_fill,
          color: AppColors.green,
          size: 22,
        ),
        text: 'Tasdiqlandi'.tr,
      ),
    };
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final Widget icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon,
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              text,
              style: AppTypography.bodySmall.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
