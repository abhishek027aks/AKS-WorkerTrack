import 'dart:developer' as developer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/models/dashboard_metrics.dart';
import 'package:aks_workertrack/repositories/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(AppDatabase.instance);
});

final dashboardMetricsProvider = FutureProvider.autoDispose
    .family<DashboardMetrics, DateTime?>((ref, date) async {
  developer.log(
    'Fetching Dashboard Metrics for date: ${date ?? 'Default'}',
    name: 'DashboardMetricsProvider',
  );

  ref.onDispose(() {
    developer.log(
      'DashboardMetricsProvider disposed for date: ${date ?? 'Default'}',
      name: 'DashboardMetricsProvider',
    );
  });

  final repository = ref.watch(dashboardRepositoryProvider);
  return repository.loadMetrics(date: date);
});