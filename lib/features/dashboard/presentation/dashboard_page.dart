import 'package:aks_workertrack/models/dashboard_metrics.dart';
import 'package:aks_workertrack/providers/dashboard_date_provider.dart';
import 'package:aks_workertrack/providers/dashboard_providers.dart';
import 'package:aks_workertrack/shared/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

// --- Theme Constants ---
// Sidebar-related colors now live in AppColors (shared/widgets/app_shell.dart).
// These remain local because they're only used by dashboard-specific widgets
// below (metric cards, charts, etc).
const Color _background = AppColors.background;
const Color _panel = AppColors.panel;
const Color _border = AppColors.border;
const Color _muted = AppColors.muted;

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDashboardDateProvider);
    final metricsAsync = ref.watch(dashboardMetricsProvider(selectedDate));
    final bool compact = MediaQuery.sizeOf(context).width < 1050;

    return Scaffold(
      backgroundColor: _background,
      drawer: compact ? const Drawer(child: AppSidebar()) : null,
      body: SafeArea(
        child: metricsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object error, StackTrace stackTrace) => _DatabaseError(
            message: error.toString(),
            onRetry: () => ref.invalidate(dashboardMetricsProvider(selectedDate)),
          ),
          data: (DashboardMetrics data) => _DashboardShell(
            metrics: data,
            compact: compact,
            selectedDate: selectedDate,
            onRefresh: () => ref.invalidate(dashboardMetricsProvider(selectedDate)),
            onDateChanged: (newDate) {
              ref.read(selectedDashboardDateProvider.notifier).setDate(newDate);
            },
          ),
        ),
      ),
    );
  }
}

class _DashboardShell extends StatelessWidget {
  const _DashboardShell({
    required this.metrics,
    required this.compact,
    required this.selectedDate,
    required this.onRefresh,
    required this.onDateChanged,
  });

  final DashboardMetrics metrics;
  final bool compact;
  final DateTime selectedDate;
  final VoidCallback onRefresh;
  final ValueChanged<DateTime> onDateChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        if (!compact) const AppSidebar(),
        Expanded(
          child: Column(
            children: <Widget>[
              _Header(compact: compact, onRefresh: onRefresh),
              Expanded(
                child: _DashboardContent(
                  metrics: metrics,
                  compact: compact,
                  selectedDate: selectedDate,
                  onDateChanged: onDateChanged,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.compact, required this.onRefresh});

  final bool compact;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => Container(
        height: 62,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _border))),
        child: Row(
          children: <Widget>[
            if (compact)
              Builder(
                builder: (context) => IconButton(
                  icon: const Icon(Icons.menu),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
            if (compact) const SizedBox(width: 8),
            const Text('Dashboard', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const Spacer(),
            if (!compact) const SizedBox(width: 375, child: _SearchBox()),
            const Spacer(),
            IconButton(
              onPressed: onRefresh,
              tooltip: 'Refresh dashboard',
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              onPressed: () => context.go('/notifications'),
              tooltip: 'Notifications',
              icon: const Icon(Icons.notifications_none),
            ),
            IconButton(
              onPressed: () => context.go('/settings'),
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
            ),
            const SizedBox(width: 10),
            const CircleAvatar(
              radius: 17,
              backgroundColor: Color(0xFF37526D),
              child: Icon(Icons.person, color: Colors.white),
            ),
            if (!compact) const SizedBox(width: 9),
            if (!compact)
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text('Contractor', style: TextStyle(fontWeight: FontWeight.w700)),
                  Text('AKS Contractor', style: TextStyle(color: _muted, fontSize: 12)),
                ],
              ),
          ],
        ),
      );
}

class _SearchBox extends StatelessWidget {
  const _SearchBox();

  @override
  Widget build(BuildContext context) => TextField(
        readOnly: true,
        onTap: () {
          // TODO: Open search modal or overlay
        },
        decoration: InputDecoration(
          hintText: 'Search workers, sites, materials...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: Container(
            margin: const EdgeInsets.all(8),
            padding: const EdgeInsets.symmetric(horizontal: 7),
            decoration: BoxDecoration(color: _border, borderRadius: BorderRadius.circular(5)),
            child: const Text('Ctrl + K', style: TextStyle(fontSize: 11, color: _muted)),
          ),
        ),
      );
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.metrics,
    required this.compact,
    required this.selectedDate,
    required this.onDateChanged,
  });

  final DashboardMetrics metrics;
  final bool compact;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final List<_MetricData> cards = <_MetricData>[
      _MetricData('Total Workers', '${metrics.totalWorkers}', Icons.groups_rounded, const Color(0xFF7138E7)),
      _MetricData('Present Today', '${metrics.presentToday}', Icons.check_circle_rounded, const Color(0xFF1EA65B)),
      _MetricData('Absent Today', '${metrics.absentToday}', Icons.person_off_rounded, const Color(0xFFEA4747)),
      _MetricData('Half Day', '${metrics.halfDayToday}', Icons.timelapse_rounded, const Color(0xFFE59A12)),
      _MetricData('Leave', '${metrics.leaveToday}', Icons.event_available_rounded, const Color(0xFF2186F3)),
      _MetricData('Active Sites', '${metrics.activeSites}', Icons.location_city_rounded, const Color(0xFF13B7B4)),
      _MetricData('Total Advance', currency.format(metrics.totalAdvance), Icons.savings_rounded, const Color(0xFF29A65A)),
      _MetricData('Total Work Value', currency.format(metrics.totalWorkValue), Icons.business_center_rounded, const Color(0xFF2876EF)),
      _MetricData('Outstanding Balance', currency.format(metrics.outstandingBalance), Icons.account_balance_wallet_rounded, const Color(0xFFF28416)),
      _MetricData('Pending Settlements', '${metrics.pendingSettlements}', Icons.receipt_long_rounded, const Color(0xFF7C3BE1)),
      _MetricData('Materials Issued', '${metrics.materialsIssued}', Icons.inventory_2_rounded, const Color(0xFF10B8B2)),
      _MetricData("Today's Work Value", currency.format(metrics.todayWorkValue), Icons.bar_chart_rounded, const Color(0xFFE2386A)),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 26, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Good Morning', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                    SizedBox(height: 4),
                    Text("Here’s what’s happening with your business today.", style: TextStyle(color: _muted)),
                  ],
                ),
              ),
              if (!compact)
                _DateControl(
                  date: selectedDate,
                  onDateSelected: onDateChanged,
                ),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final int columns = constraints.maxWidth > 1400
                  ? 6
                  : constraints.maxWidth > 1050
                      ? 4
                      : 2;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: cards.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisExtent: 103,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                ),
                itemBuilder: (BuildContext context, int index) => _MetricCard(data: cards[index]),
              );
            },
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool twoColumns = constraints.maxWidth > 900;
              const overview = _EmptyChart(title: 'Attendance Overview (This Month)', icon: Icons.show_chart_rounded, message: 'No attendance data for this month');
              const workTrend = _EmptyChart(title: 'Work Value Trend', icon: Icons.bar_chart_rounded, message: 'No work entries for this month');
              const activity = _ActivityPanel();

              return twoColumns
                  ? const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: overview),
                        SizedBox(width: 14),
                        Expanded(child: workTrend),
                        SizedBox(width: 14),
                        SizedBox(width: 330, child: activity),
                      ],
                    )
                  : const Column(
                      children: <Widget>[
                        overview,
                        SizedBox(height: 14),
                        workTrend,
                        SizedBox(height: 14),
                        activity,
                      ],
                    );
            },
          ),
        ],
      ),
    );
  }
}

class _DateControl extends StatelessWidget {
  const _DateControl({required this.date, required this.onDateSelected});

  final DateTime date;
  final ValueChanged<DateTime> onDateSelected;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () async {
          final DateTime? picked = await showDatePicker(
            context: context,
            initialDate: date,
            firstDate: DateTime(2020),
            lastDate: DateTime(2030),
          );
          if (picked != null && picked != date) {
            onDateSelected(picked);
          }
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: _panel,
            border: Border.all(color: _border),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(DateFormat('dd MMMM yyyy').format(date)),
              const SizedBox(width: 18),
              const Icon(Icons.calendar_month_outlined, size: 18),
            ],
          ),
        ),
      );
}

class _MetricData {
  const _MetricData(this.label, this.value, this.icon, this.color);
  final String label, value;
  final IconData icon;
  final Color color;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.data});
  final _MetricData data;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(10), border: Border.all(color: _border)),
        child: Row(
          children: <Widget>[
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: data.color,
                borderRadius: BorderRadius.circular(11),
                boxShadow: <BoxShadow>[BoxShadow(color: data.color.withValues(alpha: .27), blurRadius: 12)],
              ),
              child: Icon(data.icon, color: Colors.white),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(data.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(data.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _EmptyChart extends StatelessWidget {
  const _EmptyChart({required this.title, required this.icon, required this.message});
  final String title, message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        height: 308,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(10), border: Border.all(color: _border)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const Spacer(),
            Center(
              child: Column(
                children: <Widget>[
                  Icon(icon, size: 42, color: const Color(0xFF4D637B)),
                  const SizedBox(height: 10),
                  Text(message, style: const TextStyle(color: _muted)),
                ],
              ),
            ),
            const Spacer(),
          ],
        ),
      );
}

class _ActivityPanel extends StatelessWidget {
  const _ActivityPanel();

  @override
  Widget build(BuildContext context) => Container(
        height: 308,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(10), border: Border.all(color: _border)),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Recent Activities', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Spacer(),
            Center(
              child: Column(
                children: <Widget>[
                  Icon(Icons.history, size: 42, color: Color(0xFF4D637B)),
                  SizedBox(height: 10),
                  Text('No activity recorded yet', style: TextStyle(color: _muted)),
                ],
              ),
            ),
            Spacer(),
          ],
        ),
      );
}

class _DatabaseError extends StatelessWidget {
  const _DatabaseError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox(
          width: 450,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(Icons.storage_rounded, color: Colors.redAccent, size: 42),
                  const SizedBox(height: 14),
                  const Text('Could not open the local database', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(message, textAlign: TextAlign.center, style: const TextStyle(color: _muted)),
                  const SizedBox(height: 18),
                  FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Retry')),
                ],
              ),
            ),
          ),
        ),
      );
}