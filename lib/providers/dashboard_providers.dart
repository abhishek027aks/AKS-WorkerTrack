import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/models/dashboard_metrics.dart';
import 'package:aks_workertrack/repositories/dashboard_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<DashboardRepository> dashboardRepositoryProvider = Provider<DashboardRepository>(
  (Ref ref) => DashboardRepository(AppDatabase.instance),
);

final FutureProvider<DashboardMetrics> dashboardMetricsProvider = FutureProvider<DashboardMetrics>(
  (Ref ref) => ref.watch(dashboardRepositoryProvider).loadMetrics(),
);
