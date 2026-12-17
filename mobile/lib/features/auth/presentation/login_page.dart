// Telegram orqali kirish ekrani (HUSHYOR.md §13.7.4, §9).
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/h_button.dart';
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
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: BlocConsumer<LoginCubit, LoginState>(
            listener: (context, state) {
              if (state is LoginSuccess) context.go('/home');
            },
            builder: (context, state) {
              return Column(
                children: [
                  const Spacer(),
                  Container(
                    width: 140,
                    height: 140,
                    decoration: const BoxDecoration(
                      color: AppColors.lavender,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.send_rounded,
                        size: 60, color: AppColors.cobalt),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  const Text('Telegram orqali kiring', style: AppTypography.h1),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    "Parol kerak emas. Telegram'da botni oching\n"
                    'va raqamingizni yuboring',
                    textAlign: TextAlign.center,
                    style: AppTypography.body,
                  ),
                  const Spacer(),
                  switch (state) {
                    LoginIdle() => HButton(
                        label: 'Telegram orqali kirish',
                        onPressed: () =>
                            context.read<LoginCubit>().startLogin(),
                      ),
                    LoginWaiting() => const Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: AppSpacing.lg),
                          Text('Tasdiqlanmoqda…', style: AppTypography.body),
                        ],
                      ),
                    LoginExpired() => HButton(
                        label: 'Qayta urinish',
                        variant: HButtonVariant.secondary,
                        onPressed: () =>
                            context.read<LoginCubit>().retry(),
                      ),
                    LoginSuccess() =>
                      const Text('✅ Muvaffaqiyatli!', style: AppTypography.h3),
                    LoginFailure() => Column(
                        children: [
                          HButton(
                            label: 'Telegram orqali kirish',
                            onPressed: () =>
                                context.read<LoginCubit>().startLogin(),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Xatolik: ${state.code}',
                            style: AppTypography.bodySmall
                                .copyWith(color: AppColors.crimson),
                          ),
                        ],
                      ),
                  },
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
