// Router (go_router) — parent flavor marshrutlari (HUSHYOR.md §12.1).
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:hushyor/app/parent_shell.dart';
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/features/auth/data/auth_repository.dart';
import 'package:hushyor/features/auth/presentation/login_page.dart';
import 'package:hushyor/features/dashboard/data/demo_dashboard_repository.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/onboarding/presentation/mode_select_page.dart';
import 'package:hushyor/features/onboarding/presentation/splash_page.dart';
import 'package:hushyor/features/onboarding/presentation/welcome_page.dart';

GoRouter buildParentRouter(ApiClient apiClient) {
  final authRepo = AuthRepository(apiClient);
  // TODO(M1): backend /children va /dashboard tayyor bo'lgach
  // ApiDashboardRepository bilan almashtirish.
  const DashboardRepository dashboardRepo = DemoDashboardRepository();

  return GoRouter(
    initialLocation: '/splash',
    // Kirgan foydalanuvchi onboarding/login'ni qayta ko'rmaydi.
    redirect: (context, state) async {
      const guestOnly = {'/onboarding', '/mode-select', '/login'};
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
        path: '/mode-select',
        builder: (context, state) => const ModeSelectPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => RepositoryProvider<AuthRepository>.value(
          value: authRepo,
          child: const LoginPage(),
        ),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => MultiRepositoryProvider(
          providers: [
            RepositoryProvider<ApiClient>.value(value: apiClient),
            RepositoryProvider<DashboardRepository>.value(value: dashboardRepo),
          ],
          child: const ParentShell(),
        ),
      ),
    ],
  );
}
