import 'package:aks_workertrack/database/app_database.dart';
import 'package:aks_workertrack/database/attendance_local_data_source.dart';
import 'package:aks_workertrack/models/attendance.dart';
import 'package:aks_workertrack/repositories/attendance_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// =============================================================================
// Repository Provider
// =============================================================================

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepository(AttendanceLocalDataSource(AppDatabase.instance));
});

// =============================================================================
// Daily Marking Grid
// =============================================================================

class AttendanceGridState {
  const AttendanceGridState({
    required this.date,
    this.entries = const <WorkerAttendanceEntry>[],
    this.pendingChanges = const <int, AttendanceStatus?>{},
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
  });

  final DateTime date;
  final List<WorkerAttendanceEntry> entries;

  /// workerId -> overridden status (null means "explicitly cleared/unmarked").
  /// Only contains entries the user has touched since the last load/save.
  final Map<int, AttendanceStatus?> pendingChanges;

  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;

  bool get hasUnsavedChanges => pendingChanges.isNotEmpty;

  /// Entries merged with any unsaved local edits — what the grid should render.
  List<WorkerAttendanceEntry> get displayEntries {
    if (pendingChanges.isEmpty) return entries;
    return entries.map((entry) {
      if (!pendingChanges.containsKey(entry.workerId)) return entry;
      final AttendanceStatus? override = pendingChanges[entry.workerId];
      return entry.copyWith(status: override, clearStatus: override == null);
    }).toList();
  }

  int countOf(AttendanceStatus status) => displayEntries.where((e) => e.status == status).length;
  int get unmarkedCount => displayEntries.where((e) => e.status == null).length;

  AttendanceGridState copyWith({
    DateTime? date,
    List<WorkerAttendanceEntry>? entries,
    Map<int, AttendanceStatus?>? pendingChanges,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AttendanceGridState(
      date: date ?? this.date,
      entries: entries ?? this.entries,
      pendingChanges: pendingChanges ?? this.pendingChanges,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final attendanceGridProvider = NotifierProvider<AttendanceGridNotifier, AttendanceGridState>(
  AttendanceGridNotifier.new,
);

class AttendanceGridNotifier extends Notifier<AttendanceGridState> {
  late final AttendanceRepository _repository;

  @override
  AttendanceGridState build() {
    _repository = ref.read(attendanceRepositoryProvider);
    final DateTime today = DateTime.now();
    Future.microtask(() => loadForDate(today));
    return AttendanceGridState(date: today);
  }

  Future<void> loadForDate(DateTime date) async {
    state = state.copyWith(date: date, isLoading: true, clearError: true, pendingChanges: const <int, AttendanceStatus?>{});
    try {
      final List<WorkerAttendanceEntry> entries = await _repository.getDailyAttendance(date);
      state = state.copyWith(entries: entries, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false, errorMessage: 'Could not load attendance for this date.');
    }
  }

  void setStatus(int workerId, AttendanceStatus? status) {
    final Map<int, AttendanceStatus?> updated = Map<int, AttendanceStatus?>.from(state.pendingChanges);
    updated[workerId] = status;
    state = state.copyWith(pendingChanges: updated);
  }

  void markAllPresent() {
    final Map<int, AttendanceStatus?> updated = <int, AttendanceStatus?>{};
    for (final WorkerAttendanceEntry entry in state.entries) {
      updated[entry.workerId] = AttendanceStatus.present;
    }
    state = state.copyWith(pendingChanges: updated);
  }

  void discardChanges() {
    state = state.copyWith(pendingChanges: const <int, AttendanceStatus?>{});
  }

  Future<bool> save() async {
    if (state.pendingChanges.isEmpty) return true;
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await _repository.saveDailyAttendance(state.date, state.pendingChanges);
      final List<WorkerAttendanceEntry> refreshed = await _repository.getDailyAttendance(state.date);
      state = state.copyWith(entries: refreshed, isSaving: false, pendingChanges: const <int, AttendanceStatus?>{});
      return true;
    } catch (_) {
      state = state.copyWith(isSaving: false, errorMessage: 'Could not save attendance.');
      return false;
    }
  }
}

// =============================================================================
// Per-Worker History
// =============================================================================

class SelectedHistoryWorkerNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int? workerId) => state = workerId;
}

final selectedHistoryWorkerIdProvider = NotifierProvider<SelectedHistoryWorkerNotifier, int?>(
  SelectedHistoryWorkerNotifier.new,
);

final attendanceHistoryProvider = FutureProvider.autoDispose.family<List<Attendance>, int>((ref, workerId) {
  final AttendanceRepository repository = ref.watch(attendanceRepositoryProvider);
  return repository.getWorkerHistory(workerId);
});

final attendanceMonthSummaryProvider = FutureProvider.autoDispose.family<Map<AttendanceStatus, int>, int>((ref, workerId) {
  final AttendanceRepository repository = ref.watch(attendanceRepositoryProvider);
  final DateTime now = DateTime.now();
  final DateTime monthStart = DateTime(now.year, now.month, 1);
  final DateTime monthEnd = DateTime(now.year, now.month + 1, 0);
  return repository.getWorkerSummary(workerId, from: monthStart, to: monthEnd);
});
