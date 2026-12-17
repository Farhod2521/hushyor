// App konfiguratsiyasi va flavor turi (HUSHYOR.md §12.2, §12.3).
enum AppFlavor { parent, child }

class AppConfig {
  const AppConfig({required this.flavor, required this.apiBaseUrl});

  final AppFlavor flavor;
  final String apiBaseUrl;
}
