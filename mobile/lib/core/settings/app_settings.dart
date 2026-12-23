// Ilova sozlamalari: til va mavzu. Telefonda saqlanadi, o'zgarganda butun
// ilova qayta chiziladi.
import 'package:flutter/material.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  AppSettings._(this._prefs);

  /// Testlar uchun: saqlamasdan, standart qiymatlar bilan.
  factory AppSettings.memory() {
    L10n.lang = AppLang.uzLatn;
    return instance = AppSettings._(null);
  }

  static const _kLang = 'settings.lang';
  static const _kTheme = 'settings.theme';

  /// Ilova bo'ylab bitta nusxa: [load] chaqirilgach mavjud.
  static late AppSettings instance;

  final SharedPreferences? _prefs;

  AppLang _lang = AppLang.uzLatn;
  ThemeMode _themeMode = ThemeMode.system;

  AppLang get lang => _lang;
  ThemeMode get themeMode => _themeMode;

  static Future<AppSettings> load() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } on Object {
      prefs = null;
    }
    final lang = prefs?.getString(_kLang);
    final theme = prefs?.getString(_kTheme);
    final s = AppSettings._(prefs)
      .._lang = AppLang.values.firstWhere(
        (l) => l.name == lang,
        orElse: () => AppLang.uzLatn,
      )
      .._themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == theme,
        orElse: () => ThemeMode.system,
      );
    L10n.lang = s._lang;
    return instance = s;
  }

  Future<void> setLang(AppLang lang) async {
    if (lang == _lang) return;
    _lang = lang;
    L10n.lang = lang;
    notifyListeners();
    await _prefs?.setString(_kLang, lang.name);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs?.setString(_kTheme, mode.name);
  }
}
