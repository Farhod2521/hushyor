// Bosh sahifa: o'z telefoni kartalari va farzandlar ro'yxati to'g'ri
// chiziladi, kichik ekranda ham overflow yo'q.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/features/alerts/alerts_api.dart';
import 'package:hushyor/features/apps/domain/app_rule.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_page.dart';
import 'package:hushyor/features/location/domain/location.dart';
import 'package:hushyor/features/location/presentation/hushyor_map.dart';
import 'package:hushyor/features/schedules/domain/schedule.dart';

class _Repo implements DashboardRepository {
  _Repo({this.guardOn = true});

  final bool guardOn;
  final locked = <String>[];

  @override
  Future<List<ChildProfile>> children() async => const [
    ChildProfile(
      id: 'c1',
      name: 'Shohrux Abdukarimov',
      avatar: 'boy',
      lastSeenMinutes: 0,
    ),
  ];

  @override
  Future<DashboardSummary> summary(String childId) async => DashboardSummary(
    guardOn: guardOn,
    hours: const [HourUsage(hour: 9, social: 120, video: 85)],
    limitMinutes: 240,
    topApps: const [
      AppUsage(name: 'Instagram', minutes: 120),
      AppUsage(name: 'YouTube', minutes: 85, ruleMode: 'blocked'),
    ],
    newAlerts: 0,
    protectionOk: true,
    deviceName: 'Xiaomi',
    deviceModel: 'Xiaomi 23090RA98G',
    androidSdk: 34,
    batteryPercent: 64,
    launches: 47,
    firstUseHour: 8,
    changePercent: -24,
  );

  @override
  Future<void> lockNow(String childId, {int? minutes}) async =>
      locked.add('$childId $minutes');

  @override
  Future<void> unlock(String childId) async {}

  @override
  Future<List<TimeRequest>> timeRequests() async => const [];

  @override
  Future<void> decideRequest(String id, {required bool approve}) async {}
}

class _AppsRepo implements AppsRepository {
  @override
  Future<AppsOverview> overview(String childId) async => AppsOverview(
    blockedAttempts: 0,
    apps: [
      for (var i = 0; i < 6; i++)
        AppRule(
          name: 'Ilova $i',
          category: AppCategory.other,
          minutes: 60 - i * 5,
          blocked: i == 1,
          limitMinutes: i == 2 ? 60 : null,
        ),
      const AppRule(name: 'Bo‘sh', category: AppCategory.other, minutes: 0),
    ],
  );

  @override
  Future<List<SiteVisit>> sites(String childId) async => [
    SiteVisit(
      domain: 'youtube.com',
      visits: 4,
      seconds: 900,
      browserLabel: 'Chrome',
      lastAt: DateTime(2026, 12, 23, 10, 15),
    ),
  ];

  @override
  Future<void> setBlocked(
    String childId,
    String packageName, {
    required bool blocked,
  }) async {}

  @override
  Future<void> setLimit(
    String childId,
    String packageName, {
    required int? minutes,
    required bool blocked,
  }) async {}
}

class _SchedulesRepo implements SchedulesRepository {
  @override
  Future<List<Schedule>> list(String childId) async => const [];

  @override
  Future<Schedule> save(String childId, Schedule schedule) async => schedule;

  @override
  Future<void> delete(String childId, String scheduleId) async {}
}

class _LocationRepo extends Fake implements LocationRepository {
  @override
  Future<ChildLocation> latest(String childId) async =>
      const ChildLocation(paired: true, permission: true);

  @override
  Future<List<Place>> places(String childId) async => const [];
}

class _AlertsRepo extends Fake implements AlertsRepository {
  @override
  Future<AlertsPageData> list({String? cursor}) async =>
      const AlertsPageData([], null);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    HushyorMap.tilesEnabled = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('uz.hushyor/guard'), (
          call,
        ) async {
          if (call.method == 'getTodaySummary') {
            return {
              'totalSeconds': 138 * 60,
              'apps': [
                {
                  'package': 'com.android.chrome',
                  'label': 'Chrome',
                  'seconds': 120,
                },
              ],
            };
          }
          return null;
        });
  });

  for (final size in const [Size(360, 780), Size(412, 915)]) {
    testWidgets('bosh sahifa ${size.width.toInt()}px', (tester) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final repo = _Repo();
      final cubit = DashboardCubit(repo);
      await cubit.load();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MultiRepositoryProvider(
              providers: [
                RepositoryProvider<AppsRepository>.value(value: _AppsRepo()),
                RepositoryProvider<SchedulesRepository>.value(
                  value: _SchedulesRepo(),
                ),
                RepositoryProvider<LocationRepository>.value(
                  value: _LocationRepo(),
                ),
                RepositoryProvider<AlertsRepository>.value(
                  value: _AlertsRepo(),
                ),
              ],
              child: BlocProvider.value(
                value: cubit,
                child: DashboardPage(
                  parentName: 'Azizbek',
                  onOpenSettings: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bugungi holat'), findsOneWidget);
      // O'lchagichda va farzand kartasida.
      expect(find.text('3 s 25 daq'), findsNWidgets(2));
      expect(find.text('Instagram'), findsOneWidget);
      await tester.tap(find.byIcon(CupertinoIcons.bell));
      await tester.pumpAndSettle();
      expect(find.text('Hozircha signal yo‘q'), findsOneWidget);
      await tester.tap(find.byIcon(CupertinoIcons.chevron_left));
      await tester.pumpAndSettle();
      // Farzand kartasi: 205 / 240 daqiqa — "Oz qoldi".
      expect(find.text('Oz qoldi'), findsOneWidget);
      expect(find.text('Yana 35 daq qoldi'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Shohrux Abdukarimov'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Farzand sahifasi.
      await tester.tap(find.text('Shohrux Abdukarimov'));
      await tester.pumpAndSettle();
      expect(find.text('3 soat 25 daqiqa'), findsOneWidget);
      expect(find.text('85%'), findsOneWidget);
      expect(find.text('Android 14'), findsOneWidget);
      final detailList = find
          .descendant(
            of: find.byType(ChildDetailPage),
            matching: find.byType(Scrollable),
          )
          .first;
      final more = find.text('Barchasini ko‘rish (6)');
      await tester.scrollUntilVisible(more, 200, scrollable: detailList);
      await tester.drag(detailList, const Offset(0, -150));
      await tester.pumpAndSettle();
      expect(find.text('Ilova 5'), findsNothing);
      expect(find.text('Bloklangan'), findsOneWidget);
      expect(find.text('Ruxsat etilgan'), findsNWidgets(3));
      await tester.tap(more);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Ilova 5'),
        200,
        scrollable: detailList,
      );
      expect(find.text('Ilova 5'), findsOneWidget);
      expect(find.text('Bo‘sh'), findsNothing);
      expect(tester.takeException(), isNull);

      // Bo'limlar: Telegram va Sayt.
      final telegram = find.text('Telegram hisobot');
      await tester.scrollUntilVisible(telegram, -200, scrollable: detailList);
      await tester.pumpAndSettle();
      await tester.tap(telegram);
      await tester.pumpAndSettle();
      expect(find.text('Bugun Telegram ishlatilmagan'), findsOneWidget);
      await tester.tap(find.text('Sayt hisobot'));
      await tester.pumpAndSettle();
      expect(find.text('youtube.com'), findsOneWidget);
      expect(find.text('4 marta · 15 daq · Chrome'), findsOneWidget);
      expect(find.text('10:15'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('Ijtimoiy tarmoq'),
        200,
        scrollable: detailList,
      );
      // Qulflash farzand sahifasidan.
      await tester.ensureVisible(find.text('Qulflash'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Qulflash'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('30 daqiqa'));
      await tester.pumpAndSettle();
      expect(repo.locked, ['c1 30']);
      ScaffoldMessenger.of(
        tester.element(find.byType(ChildDetailPage)),
      ).removeCurrentSnackBar();
      await tester.pumpAndSettle();
      final location = find.text('Joylashuv');
      await tester.scrollUntilVisible(location, 200, scrollable: detailList);
      await tester.pumpAndSettle();
      await tester.tap(location);
      await tester.pumpAndSettle();
      expect(find.text('Hali joylashuv kelmagan'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await cubit.close();
    });
  }

  testWidgets('himoya o‘chiq bo‘lsa, bosh sahifa ogohlantiradi (ruscha)', (
    tester,
  ) async {
    L10n.lang = AppLang.ru;
    addTearDown(() => L10n.lang = AppLang.uzLatn);
    tester.view.physicalSize = const Size(360, 780) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final cubit = DashboardCubit(_Repo(guardOn: false));
    await cubit.load();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider.value(
            value: cubit,
            child: DashboardPage(parentName: 'Azizbek', onOpenSettings: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Требуют внимания: 1'), findsOneWidget);
    expect(find.text('Без защиты'), findsOneWidget);
    expect(find.text('Норма'), findsNothing);
    expect(tester.takeException(), isNull);
    await cubit.close();
  });
}
