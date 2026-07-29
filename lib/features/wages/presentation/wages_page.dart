import 'package:aks_workertrack/features/wages/presentation/providers/wage_provider.dart';
import 'package:aks_workertrack/models/wage.dart';
import 'package:aks_workertrack/shared/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

class WagesPage extends ConsumerWidget {
  const WagesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime month = ref.watch(selectedWageMonthProvider);
    final SelectedWageMonthNotifier monthNotifier = ref.read(selectedWageMonthProvider.notifier);
    final AsyncValue<List<WorkerWageSummary>> summaryAsync = ref.watch(monthlyWageSummaryProvider);

    return AppShell(
      title: 'Wages',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: <Widget>[
                IconButton(icon: const Icon(Icons.chevron_left), onPressed: monthNotifier.previousMonth),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.panel,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(DateFormat('MMMM yyyy').format(month), style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                IconButton(icon: const Icon(Icons.chevron_right), onPressed: monthNotifier.nextMonth),
                const Spacer(),
                summaryAsync.maybeWhen(
                  data: (summary) {
                    final double total = summary.fold<double>(0, (sum, s) => sum + s.totalWage);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.blue.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('Total Wages: ${_currency.format(total)}', style: const TextStyle(color: AppColors.blue, fontWeight: FontWeight.w800)),
                    );
                  },
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          Expanded(
            child: summaryAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('Could not load wages: $error', style: const TextStyle(color: AppColors.muted))),
              data: (summary) => summary.isEmpty
                  ? const Center(child: Text('No active workers.', style: TextStyle(color: AppColors.muted)))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      children: <Widget>[
                        const _WageHeaderRow(),
                        const SizedBox(height: 6),
                        ...summary.map((s) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _WageRow(summary: s),
                            )),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WageHeaderRow extends StatelessWidget {
  const _WageHeaderRow();

  @override
  Widget build(BuildContext context) {
    const TextStyle style = TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w700);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: <Widget>[
          Expanded(flex: 3, child: Text('WORKER', style: style)),
          Expanded(child: Text('PRESENT', style: style, textAlign: TextAlign.center)),
          Expanded(child: Text('HALF DAY', style: style, textAlign: TextAlign.center)),
          Expanded(child: Text('ABSENT', style: style, textAlign: TextAlign.center)),
          Expanded(child: Text('LEAVE', style: style, textAlign: TextAlign.center)),
          Expanded(flex: 2, child: Text('WAGE', style: style, textAlign: TextAlign.right)),
        ],
      ),
    );
  }
}

class _WageRow extends StatelessWidget {
  const _WageRow({required this.summary});
  final WorkerWageSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(summary.workerName, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(summary.workerCode, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          Expanded(child: Text('${summary.presentDays}', textAlign: TextAlign.center)),
          Expanded(child: Text('${summary.halfDays}', textAlign: TextAlign.center)),
          Expanded(child: Text('${summary.absentDays}', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted))),
          Expanded(child: Text('${summary.leaveDays}', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted))),
          Expanded(
            flex: 2,
            child: Text(
              _currency.format(summary.totalWage),
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF21C77A)),
            ),
          ),
        ],
      ),
    );
  }
}
