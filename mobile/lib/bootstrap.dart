// App bootstrap — ikkala flavor uchun umumiy (HUSHYOR.md §12.3).
import 'package:flutter/material.dart';
import 'package:hushyor/app/app_config.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/theme.dart';
import 'package:hushyor/core/theme/typography.dart';

void bootstrap(AppConfig config) {
  runApp(_HushyorApp(config: config));
}

class _HushyorApp extends StatelessWidget {
  const _HushyorApp({required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: config.flavor == AppFlavor.parent ? 'Hushyor' : 'Hushyor Kids',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: _SplashScreen(config: config),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen({required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    // M0 placeholder splash: §13.7.1 — kobalt fon, oq qalqon-ko'z.
    // Router (go_router) M1'da ulanadi.
    final isParent = config.flavor == AppFlavor.parent;
    return Scaffold(
      backgroundColor:
          isParent ? Theme.of(context).colorScheme.primary : AppColors.coral,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.shield_outlined, size: 88, color: Colors.white),
            const SizedBox(height: 16),
            Text(
              isParent ? 'Hushyor' : 'Hushyor Kids',
              style: AppTypography.h2.copyWith(color: Colors.white),
            ),
            if (isParent) ...[
              const SizedBox(height: 8),
              Text(
                "Ongingiz o'zingizda qolsin",
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Colors.white70),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
