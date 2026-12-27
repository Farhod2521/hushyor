// Farzand telefoni: bosh sahifa va "Ilovalar" kichik ekranda ham to'g'ri
// chiziladi (ma'lumot native qismdan).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hushyor/features/link/my_usage_page.dart';

Map<String, Object?> _app(String label, int seconds, {String? rule}) => {
  'package': 'pkg.$label',
  'label': label,
  'seconds': seconds,
  'launches': 3,
  'ruleMode': rule,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('uz.hushyor/guard'), (
          call,
        ) async {
          switch (call.method) {
            case 'getStatus':
              return {
                'linked': true,
                'usageAccess': true,
                'accessibility': true,
                'lastSyncAt': DateTime.now().millisecondsSinceEpoch,
                'childName': 'Abdikarimov Farhod',
                'childAvatar': 'boy_1',
              };
            case 'getTodaySummary':
              final all = (call.arguments as Map)['all'] == true;
              return {
                'usageAccess': true,
                'totalSeconds': 151 * 60,
                'yesterdaySeconds': 300 * 60,
                'firstUseHour': 7,
                'manufacturer': 'Xiaomi',
                'model': '23090RA98G',
                'sdk': 34,
                'battery': 29,
                'apps': [
                  _app('Instagram', 59 * 60, rule: 'blocked'),
                  _app('Chess', 29 * 60),
                  _app('Plus', 24 * 60),
                  _app('Soat', 17 * 60),
                  _app('Telegram', 10 * 60),
                  if (all) _app('Kalkulyator', 0),
                ],
              };
          }
          return null;
        });
  });

  for (final size in const [Size(360, 780), Size(412, 915)]) {
    testWidgets('farzand bosh sahifasi ${size.width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MyUsagePage(name: 'Farhod', onOpenSettings: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Abdikarimov Farhod'), findsOneWidget);
      expect(find.text('Xiaomi 23090RA98G  ·  '), findsNothing);
      expect(find.text('−50% kechagidan'), findsOneWidget);
      expect(find.text('Barchasini ko‘rish (5)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: MyAppsTab())),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kalkulyator'), findsOneWidget);
      expect(find.text('Bugun ochilmagan'), findsOneWidget);
      expect(find.text('Bloklangan (1)'), findsOneWidget);
      await tester.tap(find.text('Bloklangan (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Chess'), findsNothing);
      expect(tester.takeException(), isNull);

      // Ota-ona telefoni: o'z ilovalari, filtr va holat tugmalarisiz.
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: OwnAppsTab())),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bugungi ekran vaqti'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Kalkulyator'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Kalkulyator'), findsOneWidget);
      expect(find.textContaining('Bloklangan'), findsNothing);
      expect(find.text('Ruxsat etilgan'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
