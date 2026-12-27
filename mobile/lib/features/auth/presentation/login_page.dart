// Telegram orqali kirish ekrani (HUSHYOR.md §13.7.4, §9).
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/navy_header.dart';
import 'package:hushyor/core/widgets/pressable.dart';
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
    return Scaffold(
      backgroundColor: AppColors.mist,
      body: BlocConsumer<LoginCubit, LoginState>(
        listener: (context, state) {
          if (state is LoginSuccess) context.go('/home');
        },
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: const [
                  NavyHeader(child: _Header()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Reveal(child: _Steps()),
                        SizedBox(height: AppSpacing.md),
                        Reveal(order: 1, child: _Trust()),
                        SizedBox(height: AppSpacing.lg),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  0,
                ),
                child: _Actions(state: state),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Pressable(
              scale: 0.9,
              semanticLabel: 'Orqaga'.tr,
              onTap: () =>
                  context.canPop() ? context.pop() : context.go('/onboarding'),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Icon(
                    CupertinoIcons.chevron_left,
                    color: AppColors.onBrand,
                    size: 26,
                  ),
                ),
              ),
            ),
            Image.asset('assets/images/logo.png', width: 28),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Hushyor',
              style: AppTypography.h3.copyWith(
                color: AppColors.onBrand,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
        Text(
          'Telegram orqali kiring'.tr,
          style: AppTypography.h1.copyWith(
            color: AppColors.onBrand,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Parol o‘ylab topish shart emas. Bir daqiqada tayyor.'.tr,
          style: AppTypography.body.copyWith(
            fontSize: 16,
            color: AppColors.onNavySoft,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

/// Uch qadam, chap tomonda tutash chiziq bilan.
class _Steps extends StatelessWidget {
  const _Steps();

  static List<(IconData, String, String)> get _items => [
    (
      CupertinoIcons.paperplane,
      'Telegram’da botimiz ochiladi'.tr,
      '“Boshlash” tugmasini bosasiz'.tr,
    ),
    (
      CupertinoIcons.phone,
      'Telefon raqamingizni yuborasiz'.tr,
      'Botdagi bitta tugma bilan'.tr,
    ),
    (
      CupertinoIcons.checkmark_shield,
      'Ilovaga qaytasiz, tayyor'.tr,
      'Hisobingiz o‘zi ochiladi'.tr,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          for (final (i, (icon, title, text)) in _items.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      IconBadge(icon: icon, size: 44),
                      if (i < _items.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            color: AppColors.hairline,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: i < _items.length - 1 ? AppSpacing.xxl : 0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTypography.body.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(text, style: AppTypography.caption),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Trust extends StatelessWidget {
  const _Trust();

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      child: Column(
        children: [
          for (final (icon, text) in [
            (CupertinoIcons.lock, 'Yozishmalaringiz o‘qilmaydi'.tr),
            (
              CupertinoIcons.shield,
              'Ma’lumotlar himoyalangan ulanishda yuboriladi'.tr,
            ),
            (
              CupertinoIcons.link,
              'Telefonni istalgan vaqtda uzishingiz mumkin'.tr,
            ),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: AppColors.brandBlue),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(text, style: AppTypography.bodySmall)),
                ],
              ),
            ),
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
          if (kDebugMode) const SizedBox(height: AppSpacing.sm),
          if (kDebugMode)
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
