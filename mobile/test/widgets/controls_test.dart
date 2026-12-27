// M3 ekranlari: kun tartibi, vaqt so'rovlari, qulflash, limit va farzandning
// "+vaqt" so'rovi. Kichik ekranda ham overflow yo'q.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hushyor/features/apps/domain/app_rule.dart';
import 'package:hushyor/features/apps/presentation/apps_cubit.dart';
import 'package:hushyor/features/apps/presentation/child_apps_page.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/control_cards.dart';
import 'package:hushyor/features/link/my_usage_page.dart';
import 'package:hushyor/features/schedules/domain/schedule.dart';
import 'package:hushyor/features/schedules/presentation/schedules_page.dart';

class _Schedules implements SchedulesRepository {
  final List<Schedule> rows = [];
  bool fail = false;

  @override
  Future<List<Schedule>> list(String childId) async => [...rows];

  @override
  Future<Schedule> save(String childId, Schedule s) async {
    if (fail) throw Exception('offline');
    final saved = s.copyWith(id: s.id ?? 's${rows.length}');
    rows
      ..removeWhere((x) => x.id == saved.id)
      ..add(saved);
    return saved;
  }

  @override
  Future<void> delete(String childId, String id) async =>
      rows.removeWhere((x) => x.id == id);
}

class _Dashboard implements DashboardRepository {
  List<TimeRequest> requests = const [
    TimeRequest(
      id: 'r1',
      childId: 'c1',
      childName: 'Ali',
      minutes: 30,
      appLabel: 'YouTube',
    ),
  ];
  DateTime? lockedUntil;
  final log = <String>[];

  @override
  Future<List<ChildProfile>> children() async => const [
    ChildProfile(id: 'c1', name: 'Ali', avatar: 'boy_1'),
  ];

  @override
  Future<DashboardSummary> summary(String childId) async => DashboardSummary(
    hours: const [],
    limitMinutes: null,
    topApps: const [],
    newAlerts: 0,
    protectionOk: true,
    lockedUntil: lockedUntil,
  );

  @override
  Future<void> lockNow(String childId, {int? minutes}) async {
    log.add('lock $childId $minutes');
    lockedUntil = DateTime.now().add(Duration(minutes: minutes!));
  }

  @override
  Future<void> unlock(String childId) async {
    log.add('unlock $childId');
    lockedUntil = null;
  }

  @override
  Future<List<TimeRequest>> timeRequests() async => requests;

  @override
  Future<void> decideRequest(String id, {required bool approve}) async {
    log.add('$id $approve');
    requests = const [];
  }
}

class _Apps implements AppsRepository {
  final log = <String>[];

  @override
  Future<AppsOverview> overview(String childId) async => const AppsOverview(
    blockedAttempts: 0,
    apps: [AppRule(name: 'YouTube', category: AppCategory.video, minutes: 20)],
  );

  @override
  Future<List<SiteVisit>> sites(String childId) async => const [];

  @override
  Future<void> setBlocked(String c, String p, {required bool blocked}) async {}

  @override
  Future<void> setLimit(
    String c,
    String p, {
    required int? minutes,
    required bool blocked,
  }) async => log.add('$p $minutes $blocked');
}

void _small(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 780) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('kun tartibi: andozani yoqish, tahrirlash, o‘chirish', (
    tester,
  ) async {
    _small(tester);
    final repo = _Schedules();
    await tester.pumpWidget(
      MaterialApp(
        home: SchedulesPage(childId: 'c1', repo: repo),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Uyqu vaqti'), findsOneWidget);
    expect(find.text('Dars vaqti'), findsOneWidget);
    expect(find.text('Oila vaqti'), findsOneWidget);

    await tester.tap(find.byType(CupertinoSwitch).first);
    await tester.pumpAndSettle();
    expect(repo.rows.single.kind, ScheduleKind.sleep);
    expect(repo.rows.single.enabled, isTrue);
    // Ro‘yxatda va hafta ko‘rinishida.
    expect(find.text('Uyqu vaqti'), findsNWidgets(2));

    // Saqlanmasa, tugma joyiga qaytadi va xabar chiqadi.
    repo.fail = true;
    await tester.tap(find.byType(CupertinoSwitch).first);
    await tester.pumpAndSettle();
    final sw = tester.widget<CupertinoSwitch>(
      find.byType(CupertinoSwitch).first,
    );
    expect(sw.value, isTrue);
    expect(find.text('O‘zgarishni saqlab bo‘lmadi'), findsOneWidget);
    repo.fail = false;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Uyqu vaqti').first);
    await tester.pumpAndSettle();
    expect(find.text('Tugashi (ertasiga)'), findsOneWidget);
    await tester.tap(find.text('Ya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(repo.rows.single.days, 63);

    await tester.tap(find.text('Uyqu vaqti').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('O‘chirib tashlash'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('O‘chirib tashlash'));
    await tester.pumpAndSettle();
    expect(repo.rows, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('yangi vaqt nomsiz saqlanmaydi', (tester) async {
    _small(tester);
    final repo = _Schedules();
    await tester.pumpWidget(
      MaterialApp(
        home: SchedulesPage(childId: 'c1', repo: repo),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yangi vaqt'));
    await tester.pumpAndSettle();
    expect(find.text('Nomini yozing'), findsOneWidget);
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(repo.rows, isEmpty);
    await tester.enterText(find.byType(CupertinoTextField), 'To‘garak');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(repo.rows.single.title, 'To‘garak');
  });

  testWidgets('so‘rovni tasdiqlash va qulflash', (tester) async {
    _small(tester);
    final repo = _Dashboard();
    final cubit = DashboardCubit(repo);
    await cubit.load();
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: Scaffold(
            body: Column(
              children: [
                const TimeRequestsSection(),
                BlocBuilder<DashboardCubit, DashboardState>(
                  builder: (_, s) => LockSection(
                    childId: 'c1',
                    until: (s as DashboardLoaded).summary.lockedUntil,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    const text = 'Ali YouTube uchun yana 30 daqiqa so‘rayapti';
    expect(find.text(text), findsOneWidget);
    await tester.tap(find.text('Ruxsat berish'));
    await tester.pumpAndSettle();
    expect(find.text(text), findsNothing);

    await tester.tap(find.text('Telefonni hozir qulflash'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 soat'));
    await tester.pumpAndSettle();
    expect(find.textContaining('gacha qulflangan'), findsOneWidget);
    await tester.tap(find.text('Qulfdan chiqarish'));
    await tester.pumpAndSettle();
    expect(find.text('Telefonni hozir qulflash'), findsOneWidget);
    expect(repo.log, ['r1 true', 'lock c1 60', 'unlock c1']);
    expect(tester.takeException(), isNull);
    await cubit.close();
  });

  testWidgets('ilovaga kunlik limit qo‘yish', (tester) async {
    _small(tester);
    final repo = _Apps();
    final cubit = AppsCubit(repo);
    await cubit.load('c1');
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const ChildAppsPage(childId: 'c1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis_vertical));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kunlik limitni o‘zgartirish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('45 daqiqa'));
    await tester.pumpAndSettle();
    expect(repo.log, ['YouTube 45 false']);
    expect(find.text('20 daq / 45 daq'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await cubit.close();
  });

  testWidgets('farzand: cheklov, qolgan vaqt va so‘rov', (tester) async {
    _small(tester);
    final sent = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('uz.hushyor/guard'),
      (call) async {
        switch (call.method) {
          case 'getStatus':
            return {
              'linked': true,
              'usageAccess': true,
              'accessibility': true,
              'restriction': {
                'kind': 'sleep',
                'title': 'Uyqu vaqti',
                'until': DateTime.utc(2026, 12, 27, 2).millisecondsSinceEpoch,
              },
            };
          case 'getTodaySummary':
            return {
              'totalSeconds': 2400,
              'apps': [
                {
                  'package': 'yt',
                  'label': 'YouTube',
                  'seconds': 2400,
                  'ruleMode': 'limited',
                  'ruleLimitMinutes': 60,
                },
              ],
            };
          case 'getTimeRequests':
            return [
              if (sent.isNotEmpty)
                {'label': 'YouTube', 'minutes': 30, 'status': 'pending'},
            ];
          case 'requestExtraTime':
            sent.add(call.arguments);
        }
        return null;
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MyUsagePage(name: 'Ali', onOpenSettings: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Uyqu vaqti'), findsOneWidget);
    expect(find.text('Ilovalar 07:00 da ochiladi'), findsOneWidget);
    expect(find.text('20 daq'), findsOneWidget);

    await tester.tap(find.text('Ko‘proq vaqt so‘rash'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('YouTube').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 daqiqa'));
    await tester.pumpAndSettle();
    expect(sent, [
      {'package': 'yt', 'minutes': 30},
    ]);
    expect(find.text('Kutilmoqda'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
