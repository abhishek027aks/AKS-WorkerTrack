import 'package:aks_workertrack/features/dashboard/presentation/dashboard_page.dart';
import 'package:aks_workertrack/features/workers/presentation/workers_page.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: <RouteBase>[
    GoRoute(
      path: '/',
      name: 'dashboard',
      builder: (BuildContext context, GoRouterState state) => const DashboardPage(),
    ),
    GoRoute(
      path: '/workers',
      name: 'workers',
      builder: (BuildContext context, GoRouterState state) => const WorkersPage(),
    ),
    GoRoute(
      path: '/workers/:id',
      name: 'workerDetails',
      builder: (BuildContext context, GoRouterState state) => WorkerDetailsPage(workerId: int.parse(state.pathParameters['id']!)),
    ),
  ],
);
