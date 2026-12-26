// "Farzand qo'shish" sahifasi: 6 katakli kod, yil tanlash, o'g'il/qiz va
// avatarlar kichik ekranda ham sig'adi.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hushyor/app/app_config.dart';
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/features/children/presentation/add_child_flow.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';

class _Repo implements DashboardRepository {
  @override
  Future<List<ChildProfile>> children() async => const [];

  @override
  Future<DashboardSummary> summary(String childId) =>
      throw UnimplementedError();

  @override
  Future<void> lockNow(String childId, {int? minutes}) async {}

  @override
  Future<void> unlock(String childId) async {}

  @override
  Future<List<TimeRequest>> timeRequests() async => const [];

  @override
  Future<void> decideRequest(String id, {required bool approve}) async {}
}

void main() {
  for (final size in const [Size(360, 740), Size(412, 915)]) {
    testWidgets('farzand qo‘shish ${size.width.toInt()}px', (tester) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final cubit = DashboardCubit(_Repo());
      await tester.pumpWidget(
        RepositoryProvider(
          create: (_) => ApiClient(
            config: const AppConfig(
              flavor: AppFlavor.parent,
              apiBaseUrl: 'http://localhost',
            ),
          ),
          child: BlocProvider.value(
            value: cubit,
            child: MaterialApp(
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () => startAddChild(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Farzand turini tanlang'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'ab3k7p');
      await tester.pump();
      expect(find.text('K'), findsOneWidget);

      await tester.tap(find.text('Qiz'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('yosh'));
      await tester.pumpAndSettle();
      expect(find.text('Tayyor'), findsOneWidget);
      await tester.tap(find.text('Tayyor'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await cubit.close();
    });
  }
}
