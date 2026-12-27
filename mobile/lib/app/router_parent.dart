// Router (go_router) — parent flavor marshrutlari (HUSHYOR.md §12.1).
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:hushyor/app/parent_shell.dart';
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/features/alerts/alerts_api.dart';
import 'package:hushyor/features/apps/data/api_apps_repository.dart';
import 'package:hushyor/features/apps/domain/app_rule.dart';
import 'package:hushyor/features/auth/data/auth_repository.dart';
import 'package:hushyor/features/auth/presentation/login_page.dart';
import 'package:hushyor/features/dashboard/data/api_dashboard_repository.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/location/data/api_location_repository.dart';
import 'package:hushyor/features/location/domain/location.dart';
import 'package:hushyor/features/onboarding/presentation/splash_page.dart';
import 'package:hushyor/features/onboarding/presentation/welcome_page.dart';
import 'package:hushyor/features/schedules/data/api_schedules_repository.dart';
import 'package:hushyor/features/schedules/domain/schedule.dart';

GoRouter buildParentRouter(ApiClient apiClient) {
  final authRepo = AuthRepository(apiClient);
  final DashboardRepository dashboardRepo = ApiDashboardRepository(apiClient);
  final AppsRepository appsRepo = ApiAppsRepository(apiClient);
  final SchedulesRepository schedulesRepo = ApiSchedulesRepository(apiClient);
  final LocationRepository locationRepo = ApiLocationRepository(apiClient);
  final AlertsRepository alertsRepo = ApiAlertsRepository(apiClient);

  return GoRouter(
    initialLocation: '/splash',
    // Kirgan foydalanuvchi onboarding/login'ni qayta ko'rmaydi.
    redirect: (context, state) async {
      const guestOnly = {'/onboarding', '/login'};
      if (guestOnly.contains(state.matchedLocation) &&
          await apiClient.hasSession) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) =>
            SplashPage(hasSession: () => apiClient.hasSession),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const WelcomePage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => MultiRepositoryProvider(
          providers: [
            RepositoryProvider<AuthRepository>.value(value: authRepo),
            RepositoryProvider<ApiClient>.value(value: apiClient),
          ],
          child: const LoginPage(),
        ),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => MultiRepositoryProvider(
          providers: [
            RepositoryProvider<ApiClient>.value(value: apiClient),
            RepositoryProvider<DashboardRepository>.value(value: dashboardRepo),
            RepositoryProvider<AppsRepository>.value(value: appsRepo),
            RepositoryProvider<SchedulesRepository>.value(value: schedulesRepo),
            RepositoryProvider<LocationRepository>.value(value: locationRepo),
            RepositoryProvider<AlertsRepository>.value(value: alertsRepo),
          ],
          child: const ParentShell(),
        ),
      ),
    ],
  );
}
