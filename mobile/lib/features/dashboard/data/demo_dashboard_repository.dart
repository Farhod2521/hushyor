// Vaqtinchalik namuna ma'lumot manbasi.
//
// Backend'da /children va /children/{id}/dashboard hali yo'q (M1/M2).
// Ular tayyor bo'lgach, ApiClient orqali ishlaydigan
// ApiDashboardRepository yoziladi va router_parent.dart da almashtiriladi.
import 'package:hushyor/features/dashboard/domain/dashboard.dart';

class DemoDashboardRepository implements DashboardRepository {
  const DemoDashboardRepository();

  static const _latency = Duration(milliseconds: 600);

  static const _children = [
    ChildProfile(id: 'demo-ali', name: 'Ali', avatar: 'boy'),
    ChildProfile(id: 'demo-malika', name: 'Malika', avatar: 'girl'),
  ];

  static const _summaries = {
    'demo-ali': DashboardSummary(
      screenTimeMinutes: 135,
      limitMinutes: 180,
      topApp: TopApp(name: 'Instagram', minutes: 55),
      newAlerts: 3,
      protectionOk: true,
    ),
    'demo-malika': DashboardSummary(
      screenTimeMinutes: 48,
      limitMinutes: 120,
      topApp: TopApp(name: 'YouTube', minutes: 31),
      newAlerts: 0,
      protectionOk: false,
    ),
  };

  @override
  Future<List<ChildProfile>> children() async {
    await Future<void>.delayed(_latency);
    return _children;
  }

  @override
  Future<DashboardSummary> summary(String childId) async {
    await Future<void>.delayed(_latency);
    return _summaries[childId]!;
  }

  @override
  Future<void> lockNow(String childId) async {
    await Future<void>.delayed(_latency);
  }
}
