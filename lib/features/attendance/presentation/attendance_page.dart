import 'package:aks_workertrack/features/attendance/presentation/providers/attendance_provider.dart';
import 'package:aks_workertrack/features/workers/presentation/providers/worker_provider.dart';
import 'package:aks_workertrack/models/attendance.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:aks_workertrack/shared/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

enum _ViewMode { markAttendance, workerHistory }

class AttendancePage extends ConsumerStatefulWidget {
  const AttendancePage({super.key});

  @override
  ConsumerState<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends ConsumerState<AttendancePage> {
  _ViewMode _mode = _ViewMode.markAttendance;

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Attendance',
      actions: <Widget>[
        SegmentedButton<_ViewMode>(
          segments: const <ButtonSegment<_ViewMode>>[
            ButtonSegment<_ViewMode>(value: _ViewMode.markAttendance, label: Text('Mark Attendance'), icon: Icon(Icons.checklist_rtl, size: 17)),
            ButtonSegment<_ViewMode>(value: _ViewMode.workerHistory, label: Text('Worker History'), icon: Icon(Icons.history, size: 17)),
          ],
          selected: <_ViewMode>{_mode},
          onSelectionChanged: (selection) => setState(() => _mode = selection.first),
        ),
      ],
      body: _mode == _ViewMode.markAttendance ? const _MarkAttendanceView() : const _WorkerHistoryView(),
    );
  }
}

// ---------------------------------------------------------------------------
// Mark Attendance (Daily Grid)
// ---------------------------------------------------------------------------

class _MarkAttendanceView extends ConsumerWidget {
  const _MarkAttendanceView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AttendanceGridState state = ref.watch(attendanceGridProvider);
    final AttendanceGridNotifier notifier = ref.read(attendanceGridProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _DateControl(
                date: state.date,
                onDateSelected: (date) => notifier.loadForDate(date),
              ),
              OutlinedButton.icon(
                onPressed: state.isLoading ? null : notifier.markAllPresent,
                icon: const Icon(Icons.done_all, size: 17),
                label: const Text('Mark All Present'),
              ),
              if (state.hasUnsavedChanges)
                TextButton.icon(
                  onPressed: notifier.discardChanges,
                  icon: const Icon(Icons.undo, size: 17),
                  label: const Text('Discard Changes'),
                ),
              const Spacer(),
              _SummaryChip(label: 'Present', count: state.countOf(AttendanceStatus.present), color: const Color(0xFF21C77A)),
              _SummaryChip(label: 'Absent', count: state.countOf(AttendanceStatus.absent), color: const Color(0xFFE05353)),
              _SummaryChip(label: 'Half Day', count: state.countOf(AttendanceStatus.halfDay), color: const Color(0xFFE0A73C)),
              _SummaryChip(label: 'Leave', count: state.countOf(AttendanceStatus.leave), color: const Color(0xFF6E8CE0)),
              _SummaryChip(label: 'Unmarked', count: state.unmarkedCount, color: AppColors.muted),
              FilledButton.icon(
                onPressed: state.hasUnsavedChanges && !state.isSaving
                    ? () async {
                        final bool ok = await notifier.save();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(ok ? 'Attendance saved.' : (ref.read(attendanceGridProvider).errorMessage ?? 'Could not save.'))),
                          );
                        }
                      }
                    : null,
                icon: state.isSaving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save_outlined, size: 17),
                label: const Text('Save'),
              ),
            ],
          ),
        ),
        if (state.errorMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: MaterialBanner(
              backgroundColor: const Color(0xFF3A1B1F),
              content: Text(state.errorMessage!, style: const TextStyle(color: Colors.white)),
              actions: <Widget>[
                TextButton(onPressed: () => notifier.loadForDate(state.date), child: const Text('Retry')),
              ],
            ),
          ),
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : state.entries.isEmpty
                  ? const Center(child: Text('No active workers to mark.', style: TextStyle(color: AppColors.muted)))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: state.displayEntries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final WorkerAttendanceEntry entry = state.displayEntries[index];
                        return _AttendanceRow(
                          entry: entry,
                          onStatusSelected: (status) => notifier.setStatus(entry.workerId, status),
                        );
                      },
                    ),
        ),
      ],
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
            color: AppColors.panel,
            border: Border.all(color: AppColors.border),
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

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label, required this.count, required this.color});
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text('$count', style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: color, fontSize: 12)),
        ],
      ),
    );
  }
}

class _AttendanceRow extends StatelessWidget {
  const _AttendanceRow({required this.entry, required this.onStatusSelected});

  final WorkerAttendanceEntry entry;
  final ValueChanged<AttendanceStatus?> onStatusSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.blue.withValues(alpha: .18),
            child: Text(
              entry.workerName.isNotEmpty ? entry.workerName[0].toUpperCase() : '?',
              style: const TextStyle(color: AppColors.blue, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(entry.workerName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                Text(entry.workerCode, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ),
          ),
          Wrap(
            spacing: 6,
            children: AttendanceStatus.values.map((status) {
              final bool selected = entry.status == status;
              return ChoiceChip(
                label: Text(status.label, style: const TextStyle(fontSize: 12)),
                selected: selected,
                onSelected: (isSelected) => onStatusSelected(isSelected ? status : null),
                showCheckmark: false,
                backgroundColor: AppColors.background,
                selectedColor: _colorFor(status),
                side: BorderSide(color: selected ? _colorFor(status) : AppColors.border),
                labelStyle: TextStyle(color: selected ? Colors.white : AppColors.muted),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Color _colorFor(AttendanceStatus status) => switch (status) {
        AttendanceStatus.present => const Color(0xFF21C77A),
        AttendanceStatus.absent => const Color(0xFFE05353),
        AttendanceStatus.halfDay => const Color(0xFFE0A73C),
        AttendanceStatus.leave => const Color(0xFF6E8CE0),
      };
}

// ---------------------------------------------------------------------------
// Worker History
// ---------------------------------------------------------------------------

class _WorkerHistoryView extends ConsumerWidget {
  const _WorkerHistoryView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final WorkerState workerState = ref.watch(workerProvider);
    final int? selectedWorkerId = ref.watch(selectedHistoryWorkerIdProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: SizedBox(
            width: 320,
            child: DropdownButtonFormField<int>(
              initialValue: selectedWorkerId,
              decoration: const InputDecoration(labelText: 'Select worker', isDense: true),
              items: workerState.workers
                  .map((Worker w) => DropdownMenuItem<int>(value: w.id, child: Text('${w.name} (${w.workerCode})')))
                  .toList(),
              onChanged: (id) => ref.read(selectedHistoryWorkerIdProvider.notifier).select(id),
            ),
          ),
        ),
        Expanded(
          child: selectedWorkerId == null
              ? const Center(child: Text('Pick a worker to view their attendance history.', style: TextStyle(color: AppColors.muted)))
              : _WorkerHistoryList(workerId: selectedWorkerId),
        ),
      ],
    );
  }
}

class _WorkerHistoryList extends ConsumerWidget {
  const _WorkerHistoryList({required this.workerId});
  final int workerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Attendance>> historyAsync = ref.watch(attendanceHistoryProvider(workerId));
    final AsyncValue<Map<AttendanceStatus, int>> summaryAsync = ref.watch(attendanceMonthSummaryProvider(workerId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: summaryAsync.when(
            loading: () => const SizedBox(height: 40),
            error: (_, _) => const SizedBox.shrink(),
            data: (summary) => Wrap(
              spacing: 10,
              children: <Widget>[
                Text('This month:', style: const TextStyle(color: AppColors.muted)),
                for (final status in AttendanceStatus.values)
                  _SummaryChip(label: status.label, count: summary[status] ?? 0, color: _colorFor(status)),
              ],
            ),
          ),
        ),
        Expanded(
          child: historyAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(child: Text('Could not load history: $error', style: const TextStyle(color: AppColors.muted))),
            data: (records) => records.isEmpty
                ? const Center(child: Text('No attendance recorded yet.', style: TextStyle(color: AppColors.muted)))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: records.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final Attendance record = records[index];
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.panel,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: <Widget>[
                            Text(DateFormat('EEE, dd MMM yyyy').format(record.date)),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: _colorFor(record.status).withValues(alpha: .16),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                record.status.label,
                                style: TextStyle(color: _colorFor(record.status), fontWeight: FontWeight.w700, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Color _colorFor(AttendanceStatus status) => switch (status) {
        AttendanceStatus.present => const Color(0xFF21C77A),
        AttendanceStatus.absent => const Color(0xFFE05353),
        AttendanceStatus.halfDay => const Color(0xFFE0A73C),
        AttendanceStatus.leave => const Color(0xFF6E8CE0),
      };
}
