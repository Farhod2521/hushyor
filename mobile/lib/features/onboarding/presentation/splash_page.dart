// Splash ekrani (rasmlar/1page.png): ko'k gradient, logo, shior, progress.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:go_router/go_router.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/features/onboarding/presentation/welcome_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({required this.hasSession, super.key});

  /// Saqlangan sessiya bormi — bor bo'lsa bosh sahifaga o'tiladi.
  final Future<bool> Function() hasSession;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 2200);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  );

  late final Future<bool> _session = widget.hasSession();

  @override
  void initState() {
    super.initState();
    _controller
      ..addStatusListener((status) async {
        if (status != AnimationStatus.completed) return;
        final loggedIn = await _session.catchError((_) => false);
        if (mounted) context.go(loggedIn ? '/home' : '/onboarding');
      })
      ..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final photo in welcomePhotos) {
      unawaited(precacheImage(AssetImage(photo), context));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1747C8), AppColors.navy],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Logo ortidagi yumshoq nur.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.25),
                    radius: 0.8,
                    colors: [AppColors.whiteTrack, Colors.transparent],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.huge,
                  ),
                  child: Column(
                    children: [
                      const Spacer(flex: 5),
                      _FadeUp(
                        controller: _controller,
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 112,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      _FadeUp(
                        controller: _controller,
                        delay: 0.1,
                        child: Text(
                          'Hushyor',
                          style: AppTypography.display.copyWith(
                            color: AppColors.onBrand,
                            fontSize: 40,
                            letterSpacing: -1,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _FadeUp(
                        controller: _controller,
                        delay: 0.2,
                        child: Text(
                          'Oilangizning raqamli\nmuvozanati uchun'.tr,
                          textAlign: TextAlign.center,
                          style: AppTypography.h3.copyWith(
                            color: AppColors.onNavySoft,
                            fontWeight: FontWeight.w500,
                            fontSize: 18,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const Spacer(flex: 4),
                      _Progress(controller: _controller),
                      const SizedBox(height: AppSpacing.huge),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 3,
      child: ClipRRect(
        borderRadius: AppRadii.pill,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) => LinearProgressIndicator(
            value: Curves.easeInOut.transform(controller.value),
            backgroundColor: AppColors.whiteTrack,
            valueColor: const AlwaysStoppedAnimation(AppColors.onBrand),
          ),
        ),
      ),
    );
  }
}

/// Elementni pastdan yuqoriga silliq chiqaradi.
class _FadeUp extends StatelessWidget {
  const _FadeUp({
    required this.controller,
    required this.child,
    this.delay = 0,
  });

  final AnimationController controller;
  final Widget child;
  final double delay;

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(
      parent: controller,
      curve: Interval(delay, delay + 0.35, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: curve,
      builder: (context, child) => Opacity(
        opacity: curve.value,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - curve.value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
