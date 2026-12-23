// App bootstrap (HUSHYOR.md §12.3). Bitta ilova: ota-ona ham, farzand ham
// shu ilovadan foydalanadi; farzand telefoni kod orqali ulanadi.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'package:hushyor/app/app_config.dart';
import 'package:hushyor/app/router_parent.dart';
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/core/settings/app_settings.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/theme.dart';

Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.load();
  runApp(_HushyorApp(config: config));
}

class _HushyorApp extends StatefulWidget {
  const _HushyorApp({required this.config});

  final AppConfig config;

  @override
  State<_HushyorApp> createState() => _HushyorAppState();
}

class _HushyorAppState extends State<_HushyorApp> with WidgetsBindingObserver {
  late final ApiClient _api = ApiClient(config: widget.config)
    ..onSessionExpired = () => _router.go('/login');
  late final GoRouter _router = buildParentRouter(_api);
  final AppSettings _settings = AppSettings.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settings.addListener(_onChanged);
    AppColors.isDark = _resolveDark();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings.removeListener(_onChanged);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _onChanged();

  bool _resolveDark() => switch (_settings.themeMode) {
    ThemeMode.dark => true,
    ThemeMode.light => false,
    ThemeMode.system =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark,
  };

  /// Til yoki mavzu o'zgardi: ranglar va matnlar statik o'qilgani uchun
  /// butun daraxt qayta quriladi (sahifalar va holat saqlanadi).
  void _onChanged() {
    AppColors.isDark = _resolveDark();
    setState(() {});
    void mark(Element e) {
      e
        ..markNeedsBuild()
        ..visitChildren(mark);
    }

    (context as Element).visitChildren(mark);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlay,
      child: MaterialApp.router(
        title: 'Hushyor',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.current(),
        locale: Locale(_settings.lang.code),
        supportedLocales: const [Locale('uz'), Locale('ru')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: _router,
      ),
    );
  }
}
