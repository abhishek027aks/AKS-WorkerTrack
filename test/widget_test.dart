import 'package:aks_workertrack/config/app.dart';
import 'package:aks_workertrack/models/dashboard_metrics.dart';
import 'package:aks_workertrack/providers/dashboard_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardMetricsProvider.overrideWith(
            (ref, date) async => const DashboardMetrics(
              totalWorkers: 0,
              presentToday: 0,
              absentToday: 0,
              halfDayToday: 0,
              leaveToday: 0,
              activeSites: 0,
              totalAdvance: 0,
              totalWorkValue: 0,
              outstandingBalance: 0,
              pendingSettlements: 0,
              materialsIssued: 0,
              todayWorkValue: 0,
            ),
          ),
        ],
        child: const WorkerTrackApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Total Workers'), findsOneWidget);
  });
}