import 'package:dash_mobile/presentation/views/activity_view.dart';
import 'package:dash_mobile/presentation/views/dashboard_view.dart';
import 'package:go_router/go_router.dart';

GoRouter buildRouter() {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        name: 'dashboard',
        builder: (context, state) => const MobileDashboardView(),
      ),
      GoRoute(
        path: '/activity',
        name: 'activity',
        builder: (context, state) => const MobileActivityView(),
      ),
    ],
  );
}
