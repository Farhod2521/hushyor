// Vaqtinchalik namuna ma'lumot manbasi.
//
// Backend'da /children/{id}/dashboard hali yo'q (M2/M3). U tayyor bo'lgach,
// ApiClient orqali ishlaydigan ApiDashboardRepository yoziladi va
// router_parent.dart da almashtiriladi.
import 'package:hushyor/features/dashboard/domain/dashboard.dart';

List<HourUsage> _hours(List<int> social, List<int> games, List<int> video) => [
      for (var i = 0; i < social.length; i++)
        HourUsage(
          hour: 8 + i,
          social: social[i],
          games: games[i],
          video: video[i],
        ),
    ];

class DemoDashboardRepository implements DashboardRepository {
  const DemoDashboardRepository();

  static const _latency = Duration(milliseconds: 500);

  static const _children = [
    ChildProfile(id: 'demo-ali', name: 'Ali', avatar: 'boy'),
    ChildProfile(id: 'demo-malika', name: 'Malika', avatar: 'girl'),
  ];

  static final _summaries = {
    'demo-ali': DashboardSummary(
      hours: _hours(
        [2, 3, 4, 4, 5, 6, 7, 9, 10, 8, 6, 4, 4, 2, 1],
        [0, 0, 1, 1, 1, 2, 3, 3, 3, 2, 1, 1, 1, 1, 0],
        [0, 1, 1, 2, 2, 4, 5, 5, 6, 5, 3, 2, 2, 1, 1],
      ),
      limitMinutes: 180,
      changePercent: -18,
      topApps: const [
        AppUsage(name: 'Instagram', minutes: 55),
        AppUsage(name: 'YouTube', minutes: 40),
        AppUsage(name: 'Telegram', minutes: 20),
      ],
      newAlerts: 3,
      protectionOk: true,
      sleepPercent: 100,
      protectionPercent: 100,
      lastSeenMinutes: 2,
      batteryPercent: 76,
      place: 'Maktabda',
      bedtime: '22:00',
      webFilterOn: true,
      isSample: true,
    ),
    'demo-malika': DashboardSummary(
      hours: _hours(
        [0, 0, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 0, 0],
        [0, 0, 0, 0, 1, 2, 2, 3, 2, 1, 1, 0, 0, 0, 0],
        [0, 0, 1, 1, 2, 3, 4, 5, 5, 4, 3, 2, 1, 0, 0],
      ),
      limitMinutes: 120,
      changePercent: 12,
      topApps: const [
        AppUsage(name: 'YouTube', minutes: 31),
        AppUsage(name: 'Roblox', minutes: 12),
        AppUsage(name: 'Telegram', minutes: 5),
      ],
      newAlerts: 0,
      protectionOk: false,
      sleepPercent: 80,
      protectionPercent: 70,
      lastSeenMinutes: 14,
      batteryPercent: 41,
      place: 'Uyda',
      bedtime: '21:30',
      webFilterOn: true,
      isSample: true,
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
