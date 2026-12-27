// Joylashuv, joylar, signallar va statistika: kichik ekranda va ruschada
// overflow yo'q, asosiy amallar repository'ga yetib boradi.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hushyor/core/guard/guard.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/features/alerts/alerts_api.dart';
import 'package:hushyor/features/alerts/alerts_page.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/link/my_usage_page.dart';
import 'package:hushyor/features/location/domain/location.dart';
import 'package:hushyor/features/location/presentation/history_page.dart';
import 'package:hushyor/features/location/presentation/hushyor_map.dart';
import 'package:hushyor/features/location/presentation/location_page.dart';
import 'package:hushyor/features/location/presentation/places_page.dart';
import 'package:hushyor/features/stats/stats_tab.dart';
import 'package:hushyor/features/stats/usage_report.dart';
import 'package:latlong2/latlong.dart';

const _home = LatLng(41.3111, 69.2797);

class _LocationRepo implements LocationRepository {
  _LocationRepo({this.now});

  final ChildLocation? now;
  final saved = <Place>[];
  final deleted = <String>[];
  final days = <DateTime>[];

  @override
  Future<ChildLocation> latest(String childId) async =>
      now ??
      ChildLocation(
        paired: true,
        permission: false,
        point: TrackPoint(at: DateTime.now(), position: _home, accuracy: 60),
        battery: 64,
        placeName: 'Uy',
        placeSince: DateTime.utc(2026, 12, 25, 9, 5),
      );

  @override
  Future<List<TrackPoint>> track(String childId, DateTime day) async {
    days.add(day);
    return [
      TrackPoint(at: DateTime.utc(2026, 12, 25, 3), position: _home),
      TrackPoint(
        at: DateTime.utc(2026, 12, 25, 5),
        position: const LatLng(41.32, 69.29),
      ),
    ];
  }

  @override
  Future<List<Visit>> visits(String childId, DateTime day) async => [
    Visit(
      position: _home,
      arrivedAt: DateTime.utc(2026, 12, 25, 3),
      leftAt: DateTime.utc(2026, 12, 25, 4),
      minutes: 60,
      placeName: 'Uy',
      placeKind: PlaceKind.home,
    ),
    Visit(
      position: const LatLng(41.32, 69.29),
      arrivedAt: DateTime.utc(2026, 12, 25, 5),
      minutes: 95,
    ),
  ];

  @override
  Future<List<Place>> places(String childId) async => const [
    Place(
      id: 'p1',
      name: 'Uy',
      kind: PlaceKind.home,
      position: _home,
      notifyExit: true,
    ),
  ];

  @override
  Future<Place> savePlace(String childId, Place place) async {
    saved.add(place);
    return place;
  }

  @override
  Future<void> deletePlace(String childId, String placeId) async =>
      deleted.add(placeId);
}

class _AlertsRepo implements AlertsRepository {
  int readCalls = 0;

  ParentAlert _a(String type, AlertSeverity s, [Map<String, dynamic>? p]) =>
      ParentAlert(
        id: type,
        childName: 'Shohrux Abdukarimov',
        type: type,
        severity: s,
        at: DateTime.now(),
        read: type == 'device_offline',
        payload: p ?? const {},
      );

  @override
  Future<AlertsPageData> list({String? cursor}) async => cursor != null
      ? AlertsPageData([_a('kelajakdagi_tur', AlertSeverity.info)], null)
      : AlertsPageData([
          _a('place_enter', AlertSeverity.info, {'place': 'Maktab'}),
          _a('place_exit', AlertSeverity.info, {'place': 'Uy'}),
          _a('limit_reached', AlertSeverity.info, {'label': 'YouTube'}),
          _a('device_offline', AlertSeverity.important),
          _a('protection_disabled', AlertSeverity.urgent, {
            'component': 'accessibility',
          }),
        ], 'c2');

  @override
  Future<void> readAll() async => readCalls++;
}

UsageReport _report(int days) {
  final today = tashkentToday();
  return UsageReport(
    previousMinutes: 100,
    days: [
      for (var i = days - 1; i >= 0; i--)
        UsageDay(
          day: DateTime(today.year, today.month, today.day - i),
          social: 60,
          games: 30,
          video: i.isEven ? 90 : 0,
          other: 15,
        ),
    ],
    apps: const [
      UsageApp(label: 'Instagram', minutes: 420),
      UsageApp(label: 'Juda uzun nomli ilova — o‘yinlar to‘plami', minutes: 5),
    ],
  );
}

Future<void> _show(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(360, 780) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: page));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> _scrollTo(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    150,
    scrollable: find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .last,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => HushyorMap.tilesEnabled = false);
  tearDown(() => L10n.lang = AppLang.uzLatn);

  Widget locationPage(_LocationRepo repo) => LocationPage(
    childId: 'c1',
    childName: 'Ali',
    avatar: 'boy_1',
    repo: repo,
  );

  testWidgets('hozirgi joy, tarix va noma’lum joyga nom berish', (
    tester,
  ) async {
    final repo = _LocationRepo();
    await _show(tester, locationPage(repo));
    expect(find.text('Ali: Uy'), findsOneWidget);
    expect(find.textContaining('64%'), findsOneWidget);
    expect(find.text('14:05 dan beri shu yerda'), findsOneWidget);
    expect(find.textContaining('ruxsat yo‘q'), findsOneWidget);

    await tester.tap(find.text('Tarix'));
    await tester.pumpAndSettle();
    expect(repo.days, [tashkentToday()]);
    await tester.tap(find.text('Kecha'));
    await tester.pumpAndSettle();
    final t = tashkentToday();
    expect(repo.days.last, DateTime(t.year, t.month, t.day - 1));

    await _scrollTo(tester, find.text('Nom berish'));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Nom berish'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.byType(CupertinoTextField));
    await tester.enterText(find.byType(CupertinoTextField), ' Bobosi ');
    await _scrollTo(tester, find.text('Saqlash'));
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(repo.saved.single.name, 'Bobosi');
    expect(repo.saved.single.id, isNull);
    expect(repo.saved.single.position.latitude, closeTo(41.32, 1e-4));
    expect(find.byType(HistoryPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('telefon ulanmagan holat', (tester) async {
    await _show(
      tester,
      locationPage(
        _LocationRepo(
          now: const ChildLocation(paired: false, permission: false),
        ),
      ),
    );
    expect(find.text('Telefon ulanmagan'), findsOneWidget);
    expect(find.textContaining('ruxsat yo‘q'), findsNothing);
  });

  testWidgets('joylar: qo‘shish, xaritani surish va o‘chirish', (tester) async {
    final repo = _LocationRepo();
    await _show(tester, PlacesPage(childId: 'c1', repo: repo, near: _home));
    expect(find.textContaining('Kelganda va ketganda'), findsOneWidget);

    await tester.tap(find.text('Joy qo‘shish'));
    await tester.pumpAndSettle();
    // Tik surish sahifani emas, xaritani suradi.
    await tester.drag(find.byType(FlutterMap), const Offset(0, 120));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text('Saqlash'));
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    // Uy bor, demak keyingisi maktab; nom yozilmasa — turining nomi.
    expect(repo.saved.single.kind, PlaceKind.school);
    expect(repo.saved.single.name, 'Maktab');
    expect(repo.saved.single.position.latitude, greaterThan(41.3115));

    await tester.tap(find.text('Uy'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text('O‘chirib tashlash'));
    await tester.tap(find.text('O‘chirib tashlash'));
    await tester.pumpAndSettle();
    expect(find.text('Joy o‘chirilsinmi?'), findsOneWidget);
    await tester.tap(find.text('O‘chirib tashlash').last);
    await tester.pumpAndSettle();
    expect(repo.deleted, ['p1']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('signallar: matn, filtr, o‘qilgan va davomi', (tester) async {
    final repo = _AlertsRepo();
    await _show(tester, AlertsPage(repo: repo));
    expect(repo.readCalls, 1);
    expect(find.text('Shohrux Abdukarimov yetib keldi: Maktab'), findsOne);
    await tester.tap(find.text('Muhim'));
    await tester.pumpAndSettle();
    expect(find.textContaining('yetib keldi'), findsNothing);
    expect(find.textContaining('ilovalarni bloklash'), findsOne);
    await tester.tap(find.text('Barchasi'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text('Yana ko‘rsatish'));
    await tester.tap(find.text('Yana ko‘rsatish'));
    await tester.pumpAndSettle();
    expect(find.text('Yana ko‘rsatish'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('statistika: 7 va 30 kun', (tester) async {
    final asked = <int>[];
    await _show(
      tester,
      Scaffold(
        body: StatsTab(
          children: const [
            ChildProfile(id: 'c1', name: 'Ali', avatar: 'boy_1'),
            ChildProfile(id: 'c2', name: 'Vali', avatar: 'boy_2'),
          ],
          loaderFor: (id) => (days) async {
            asked.add(days);
            return _report(days);
          },
        ),
      ),
    );
    expect(find.text('Kuniga o‘rtacha'), findsOneWidget);
    expect(find.textContaining('% oldingi davrdan'), findsOneWidget);
    await tester.tap(find.text('30 kun'));
    await tester.pumpAndSettle();
    expect(asked, [7, 30]);
    await _scrollTo(tester, find.text('Instagram'));
    expect(tester.takeException(), isNull);
  });

  test('o‘rtacha faqat ma’lumot bor kunlardan', () {
    final r = UsageReport(
      previousMinutes: 200,
      days: [
        UsageDay(day: DateTime(2026, 12)),
        UsageDay(day: DateTime(2026, 12, 2), social: 60),
        UsageDay(day: DateTime(2026, 12, 3), other: 40),
      ],
      apps: const [],
    );
    expect(r.average, 50);
    expect(r.changePercent, -50);
  });

  testWidgets('ruxsat kartasi: nima yig‘ilishi so‘rovdan oldin aytiladi', (
    tester,
  ) async {
    for (final access in [
      LocationAccess.denied,
      LocationAccess.foreground,
      LocationAccess.off,
    ]) {
      var allowed = 0;
      await _show(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: NeedLocation(
              access: access,
              onAllow: () => allowed++,
              onAppDetails: () {},
            ),
          ),
        ),
      );
      expect(find.textContaining('ilova yopiq bo‘lganda ham'), findsOneWidget);
      await tester.tap(
        find.text(switch (access) {
          LocationAccess.denied => 'Joylashuvni yoqish',
          LocationAccess.foreground => 'Har doim ruxsat berish',
          _ => 'Sozlamani ochish',
        }),
      );
      expect(allowed, 1);
    }
  });

  testWidgets('ruscha matnlar 360px ga sig‘adi', (tester) async {
    L10n.lang = AppLang.ru;
    await _show(tester, locationPage(_LocationRepo()));
    expect(find.text('История'), findsOneWidget);
    await _show(tester, HistoryPage(childId: 'c1', repo: _LocationRepo()));
    await _show(tester, PlacesPage(childId: 'c1', repo: _LocationRepo()));
    await _show(tester, AlertsPage(repo: _AlertsRepo()));
    await _show(
      tester,
      Scaffold(
        body: StatsTab(
          ownPhone: true,
          loaderFor: (_) =>
              (days) async => _report(days),
        ),
      ),
    );
  });
}
