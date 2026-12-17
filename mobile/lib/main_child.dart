// Child flavor kirish nuqtasi.
//
// Ishga tushirish (Windows'da D:\ yo'lidan, HUSHYOR.md §12.2):
// flutter run --flavor child -t lib/main_child.dart --dart-define=API_BASE_URL=http://10.0.2.2:9000/api/v1
import 'package:hushyor/app/app_config.dart';
import 'package:hushyor/bootstrap.dart';

void main() {
  const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:9000/api/v1',
  );
  bootstrap(const AppConfig(flavor: AppFlavor.child, apiBaseUrl: apiBaseUrl));
}
