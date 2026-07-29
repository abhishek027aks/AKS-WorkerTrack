import 'package:aks_workertrack/features/advances/presentation/advances_page.dart';
import 'package:aks_workertrack/features/attendance/presentation/attendance_page.dart';
import 'package:aks_workertrack/features/backup/presentation/backup_page.dart';
import 'package:aks_workertrack/features/dashboard/presentation/dashboard_page.dart';
import 'package:aks_workertrack/features/materials/presentation/materials_page.dart';
import 'package:aks_workertrack/features/notifications/presentation/notifications_page.dart';
import 'package:aks_workertrack/features/reports/presentation/reports_page.dart';
import 'package:aks_workertrack/features/settings/presentation/settings_page.dart';
import 'package:aks_workertrack/features/settlement/presentation/settlement_page.dart';
import 'package:aks_workertrack/features/sites/presentation/sites_page.dart';
import 'package:aks_workertrack/features/wages/presentation/wages_page.dart';
import 'package:aks_workertrack/features/work_entries/presentation/work_entries_page.dart';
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
    GoRoute(
      path: '/sites',
      name: 'sites',
      builder: (BuildContext context, GoRouterState state) => const SitesPage(),
    ),
    GoRoute(
      path: '/attendance',
      name: 'attendance',
      builder: (BuildContext context, GoRouterState state) => const AttendancePage(),
    ),
    GoRoute(
      path: '/wages',
      name: 'wages',
      builder: (BuildContext context, GoRouterState state) => const WagesPage(),
    ),
    GoRoute(
      path: '/advances',
      name: 'advances',
      builder: (BuildContext context, GoRouterState state) => const AdvancesPage(),
    ),
    GoRoute(
      path: '/work-entries',
      name: 'workEntries',
      builder: (BuildContext context, GoRouterState state) => const WorkEntriesPage(),
    ),
    GoRoute(
      path: '/materials',
      name: 'materials',
      builder: (BuildContext context, GoRouterState state) => const MaterialsPage(),
    ),
    GoRoute(
      path: '/settlement',
      name: 'settlement',
      builder: (BuildContext context, GoRouterState state) => const SettlementPage(),
    ),
    GoRoute(
      path: '/reports',
      name: 'reports',
      builder: (BuildContext context, GoRouterState state) => const ReportsPage(),
    ),
    GoRoute(
      path: '/backup',
      name: 'backup',
      builder: (BuildContext context, GoRouterState state) => const BackupPage(),
    ),
    GoRoute(
      path: '/notifications',
      name: 'notifications',
      builder: (BuildContext context, GoRouterState state) => const NotificationsPage(),
    ),
    GoRoute(
      path: '/settings',
      name: 'settings',
      builder: (BuildContext context, GoRouterState state) => const SettingsPage(),
    ),
  ],
);
