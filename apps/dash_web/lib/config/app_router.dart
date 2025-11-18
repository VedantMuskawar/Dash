import 'package:dash_web/presentation/views/dashboard_view.dart';
import 'package:dash_web/presentation/views/users_view.dart';
import 'package:go_router/go_router.dart';

GoRouter buildRouter() {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        name: 'dashboard',
        builder: (context, state) => const WebDashboardView(),
      ),
      GoRoute(
        path: '/users',
        name: 'users',
        builder: (context, state) => const WebUsersView(),
      ),
    ],
  );
}
