// App bootstrap — ikkala flavor uchun umumiy (HUSHYOR.md §12.3).
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:hushyor/app/app_config.dart';
import 'package:hushyor/app/router_parent.dart';
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/core/theme/theme.dart';

void bootstrap(AppConfig config) {
  runApp(_HushyorApp(config: config));
}

class _HushyorApp extends StatefulWidget {
  const _HushyorApp({required this.config});

  final AppConfig config;

  @override
  State<_HushyorApp> createState() => _HushyorAppState();
}

class _HushyorAppState extends State<_HushyorApp> {
  late final ApiClient _api = ApiClient(config: widget.config)
    ..onSessionExpired = () => _router.go('/login');
  late final GoRouter _router = buildParentRouter(_api);

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    final router = _router;
    return MaterialApp.router(
      title: config.flavor == AppFlavor.parent ? 'Hushyor' : 'Hushyor Kids',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
    );
  }
}
