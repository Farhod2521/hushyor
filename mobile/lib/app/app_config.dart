// App konfiguratsiyasi va flavor turi (HUSHYOR.md §12.2, §12.3).
/// Sozlamalarda ko‘rinadi; pubspec.yaml dagi versiya bilan bir xil
/// (test tekshiradi).
const appVersion = '0.1.7';

enum AppFlavor { parent }

class AppConfig {
  const AppConfig({required this.flavor, required this.apiBaseUrl});

  final AppFlavor flavor;
  final String apiBaseUrl;
}
