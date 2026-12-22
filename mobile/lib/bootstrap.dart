// App bootstrap (HUSHYOR.md §12.3). Bitta ilova: ota-ona ham, farzand ham
// shu ilovadan foydalanadi; farzand telefoni kod orqali ulanadi.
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
    return MaterialApp.router(
      title: 'Hushyor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: _router,
    );
  }
}
