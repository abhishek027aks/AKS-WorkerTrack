import 'package:aks_workertrack/features/workers/presentation/providers/worker_provider.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:aks_workertrack/models/worker_financial_summary.dart';
import 'package:aks_workertrack/providers/worker_financial_provider.dart';
import 'package:aks_workertrack/shared/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

final _financialCurrency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

class WorkersPage extends ConsumerWidget {
  const WorkersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final WorkerState state = ref.watch(workerProvider);
    final WorkerNotifier notifier = ref.read(workerProvider.notifier);

    return AppShell(
      title: 'Workers',
      actions: <Widget>[
        if (state.isSelectionMode) ...<Widget>[
          Text('${state.selectedCount} selected', style: const TextStyle(color: AppColors.muted)),
          const SizedBox(width: 10),
          TextButton.icon(
            onPressed: () async {
              await notifier.batchArchive();
            },
            icon: const Icon(Icons.archive_outlined, size: 18),
            label: const Text('Archive'),
          ),
          IconButton(
            tooltip: 'Clear selection',
            onPressed: notifier.clearSelection,
            icon: const Icon(Icons.close),
          ),
          const SizedBox(width: 6),
        ] else
          FilledButton.icon(
            onPressed: () => _openWorkerForm(context, ref),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Worker'),
          ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: _WorkerFilterBar(state: state, notifier: notifier),
          ),
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: MaterialBanner(
                backgroundColor: const Color(0xFF3A1B1F),
                content: Text(state.errorMessage!, style: const TextStyle(color: Colors.white)),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => ref.read(workerProvider.notifier).refresh(),
                    child: const Text('Dismiss'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: state.isLoading && state.workers.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.workers.isEmpty
                    ? const _EmptyWorkers()
                    : RefreshIndicator(
                        onRefresh: notifier.refresh,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          itemCount: state.workers.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final Worker worker = state.workers[index];
                            return _WorkerRow(
                              worker: worker,
                              selected: state.selectedWorkerIds.contains(worker.id),
                              selectionMode: state.isSelectionMode,
                              onTap: () {
                                if (state.isSelectionMode) {
                                  notifier.toggleSelection(worker.id);
                                } else {
                                  context.go('/workers/${worker.id}');
                                }
                              },
                              onLongPress: () => notifier.toggleSelection(worker.id),
                              onEdit: () => _openWorkerForm(context, ref, worker: worker),
                              onArchiveToggle: () async {
                                if (worker.isArchived) {
                                  await notifier.restoreWorker(worker.id);
                                } else {
                                  await notifier.archiveWorker(worker.id);
                                }
                              },
                              onDelete: () => _confirmDelete(context, ref, worker),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _openWorkerForm(BuildContext context, WidgetRef ref, {Worker? worker}) async {
    final WorkerInput? input = await showDialog<WorkerInput>(
      context: context,
      builder: (context) => _WorkerFormDialog(worker: worker),
    );
    if (input == null) return;

    final WorkerNotifier notifier = ref.read(workerProvider.notifier);
    final bool ok = worker == null
        ? await notifier.addWorker(input)
        : await notifier.updateWorker(worker, input);

    if (!context.mounted) return;
    if (!ok) {
      final String? message = ref.read(workerProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message ?? 'Could not save worker.')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Worker worker) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete worker?'),
        content: Text('This permanently deletes ${worker.name} (${worker.workerCode}) and cannot be undone.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(workerProvider.notifier).deleteWorker(worker);
    }
  }
}

// ---------------------------------------------------------------------------
// Filter Bar
// ---------------------------------------------------------------------------

class _WorkerFilterBar extends StatelessWidget {
  const _WorkerFilterBar({required this.state, required this.notifier});

  final WorkerState state;
  final WorkerNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        SizedBox(
          width: 280,
          child: TextField(
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search by name, code, mobile...',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              filled: true,
              fillColor: AppColors.panel,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
            onChanged: notifier.search,
          ),
        ),
        _StatusChip(
          label: 'Active',
          selected: state.filter.statuses.contains(WorkerStatus.active),
          onSelected: (isSelected) => _toggleStatus(WorkerStatus.active, isSelected),
        ),
        _StatusChip(
          label: 'Inactive',
          selected: state.filter.statuses.contains(WorkerStatus.inactive),
          onSelected: (isSelected) => _toggleStatus(WorkerStatus.inactive, isSelected),
        ),
        _StatusChip(
          label: 'Archived',
          selected: state.filter.statuses.contains(WorkerStatus.archived),
          onSelected: (isSelected) => _toggleStatus(WorkerStatus.archived, isSelected),
        ),
        if (state.filter.hasFilter)
          TextButton.icon(
            onPressed: notifier.clearFilters,
            icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
            label: const Text('Clear filters'),
          ),
      ],
    );
  }

  void _toggleStatus(WorkerStatus status, bool isSelected) {
    final Set<WorkerStatus> updated = Set<WorkerStatus>.from(state.filter.statuses);
    if (isSelected) {
      updated.add(status);
    } else {
      updated.remove(status);
    }
    if (updated.isEmpty) updated.add(status); // don't allow zero statuses selected
    notifier.updateStatusFilter(updated);
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.selected, required this.onSelected});

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      backgroundColor: AppColors.panel,
      selectedColor: AppColors.blue,
      side: const BorderSide(color: AppColors.border),
      labelStyle: TextStyle(color: selected ? Colors.white : AppColors.muted, fontSize: 13),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty State
// ---------------------------------------------------------------------------

class _EmptyWorkers extends StatelessWidget {
  const _EmptyWorkers();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.groups_outlined, size: 52, color: Color(0xFF4D637B)),
          SizedBox(height: 12),
          Text('No workers found', style: TextStyle(color: AppColors.muted, fontSize: 15)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Worker Row
// ---------------------------------------------------------------------------

class _WorkerRow extends StatelessWidget {
  const _WorkerRow({
    required this.worker,
    required this.selected,
    required this.selectionMode,
    required this.onTap,
    required this.onLongPress,
    required this.onEdit,
    required this.onArchiveToggle,
    required this.onDelete,
  });

  final Worker worker;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onEdit;
  final VoidCallback onArchiveToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.panel,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? AppColors.blue : AppColors.border),
          ),
          child: Row(
            children: <Widget>[
              if (selectionMode)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Checkbox(value: selected, onChanged: (_) => onLongPress()),
                ),
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.blue.withValues(alpha: .18),
                child: Text(worker.initials, style: const TextStyle(color: AppColors.blue, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(worker.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(worker.workerCode, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(worker.hasMobile ? worker.mobile! : '—', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(worker.dailyWage),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              SizedBox(width: 100, child: _StatusBadge(status: worker.status)),
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined, size: 19),
                onPressed: onEdit,
              ),
              IconButton(
                tooltip: worker.isArchived ? 'Restore' : 'Archive',
                icon: Icon(worker.isArchived ? Icons.unarchive_outlined : Icons.archive_outlined, size: 19),
                onPressed: onArchiveToggle,
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline, size: 19, color: Colors.redAccent),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final WorkerStatus status;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (status) {
      WorkerStatus.active => const Color(0xFF21C77A),
      WorkerStatus.inactive => const Color(0xFFE0A73C),
      WorkerStatus.archived => const Color(0xFF8592A6),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(20),
      ),
      alignment: Alignment.center,
      child: Text(
        status.label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add / Edit Form Dialog
// ---------------------------------------------------------------------------

class _WorkerFormDialog extends StatefulWidget {
  const _WorkerFormDialog({this.worker});
  final Worker? worker;

  @override
  State<_WorkerFormDialog> createState() => _WorkerFormDialogState();
}

class _WorkerFormDialogState extends State<_WorkerFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _mobileController;
  late final TextEditingController _addressController;
  late final TextEditingController _aadhaarController;
  late final TextEditingController _emergencyController;
  late final TextEditingController _dailyWageController;
  late final TextEditingController _overtimeController;
  late final TextEditingController _notesController;

  Gender? _gender;
  String? _bloodGroup;
  late DateTime _joinedOn;

  @override
  void initState() {
    super.initState();
    final Worker? w = widget.worker;
    _nameController = TextEditingController(text: w?.name ?? '');
    _mobileController = TextEditingController(text: w?.mobile ?? '');
    _addressController = TextEditingController(text: w?.address ?? '');
    _aadhaarController = TextEditingController(text: w?.aadhaar ?? '');
    _emergencyController = TextEditingController(text: w?.emergencyContact ?? '');
    _dailyWageController = TextEditingController(text: w != null ? w.dailyWage.toStringAsFixed(0) : '');
    _overtimeController = TextEditingController(text: w != null ? w.overtimeRate.toStringAsFixed(0) : '0');
    _notesController = TextEditingController(text: w?.notes ?? '');
    _gender = w?.gender;
    _bloodGroup = w?.bloodGroup;
    _joinedOn = w?.joinedOn ?? DateTime.now();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    _aadhaarController.dispose();
    _emergencyController.dispose();
    _dailyWageController.dispose();
    _overtimeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isEdit = widget.worker != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Worker' : 'Add Worker'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Full Name *'),
                  validator: (value) => WorkerValidator.isValidName(value ?? '')
                      ? null
                      : WorkerValidationMessage.invalidName,
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: DropdownButtonFormField<Gender>(
                        initialValue: _gender,
                        decoration: const InputDecoration(labelText: 'Gender'),
                        items: Gender.values
                            .map((g) => DropdownMenuItem<Gender>(value: g, child: Text(g.label)))
                            .toList(),
                        onChanged: (value) => setState(() => _gender = value),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _bloodGroup,
                        decoration: const InputDecoration(labelText: 'Blood Group'),
                        items: BloodGroups.values
                            .map((bg) => DropdownMenuItem<String>(value: bg, child: Text(bg)))
                            .toList(),
                        onChanged: (value) => setState(() => _bloodGroup = value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _mobileController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Mobile Number'),
                  validator: (value) => WorkerValidator.isValidMobile(value)
                      ? null
                      : WorkerValidationMessage.invalidMobile,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _aadhaarController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Aadhaar / ID Number'),
                  validator: (value) => WorkerValidator.isValidAadhaar(value)
                      ? null
                      : WorkerValidationMessage.invalidAadhaar,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(labelText: 'Address'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emergencyController,
                  decoration: const InputDecoration(labelText: 'Emergency Contact'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _dailyWageController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Daily Wage (Rs) *'),
                        validator: (value) {
                          final double? wage = double.tryParse(value ?? '');
                          return (wage != null && WorkerValidator.isValidDailyWage(wage))
                              ? null
                              : WorkerValidationMessage.invalidDailyWage;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _overtimeController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Overtime Rate (Rs/hr)'),
                        validator: (value) {
                          final double rate = double.tryParse(value ?? '0') ?? 0;
                          return WorkerValidator.isValidOvertimeRate(rate)
                              ? null
                              : WorkerValidationMessage.invalidOvertimeRate;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: _joinedOn,
                      firstDate: DateTime(2015),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) setState(() => _joinedOn = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Joined On'),
                    child: Text(DateFormat('dd MMMM yyyy').format(_joinedOn)),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(labelText: 'Notes'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: _submit,
          child: Text(isEdit ? 'Save Changes' : 'Add Worker'),
        ),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final WorkerInput input = WorkerInput(
      name: _nameController.text,
      joinedOn: _joinedOn,
      dailyWage: double.tryParse(_dailyWageController.text) ?? 0,
      overtimeRate: double.tryParse(_overtimeController.text) ?? 0,
      gender: _gender,
      mobile: _mobileController.text,
      address: _addressController.text,
      aadhaar: _aadhaarController.text,
      emergencyContact: _emergencyController.text,
      bloodGroup: _bloodGroup,
      notes: _notesController.text,
    );

    Navigator.of(context).pop(input);
  }
}

// ---------------------------------------------------------------------------
// Worker Details Page
// ---------------------------------------------------------------------------

class WorkerDetailsPage extends ConsumerWidget {
  const WorkerDetailsPage({
    super.key,
    required this.workerId,
  });

  final int workerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final WorkerState state = ref.watch(workerProvider);
    Worker? worker;
    for (final w in state.workers) {
      if (w.id == workerId) {
        worker = w;
        break;
      }
    }

    return AppShell(
      title: worker?.name ?? 'Worker Details',
      body: worker == null
          ? const Center(child: Text('Worker not found', style: TextStyle(color: AppColors.muted)))
          : Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppColors.panel,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: AppColors.blue.withValues(alpha: .18),
                            child: Text(worker.initials, style: const TextStyle(color: AppColors.blue, fontWeight: FontWeight.w700, fontSize: 18)),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(worker.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                              Text(worker.workerCode, style: const TextStyle(color: AppColors.muted)),
                            ],
                          ),
                          const Spacer(),
                          _StatusBadge(status: worker.status),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _WorkerFinancialSummaryCard(workerId: worker.id),
                      const SizedBox(height: 20),
                      const Divider(color: AppColors.border),
                      const SizedBox(height: 12),
                      _DetailRow(label: 'Mobile', value: worker.mobile ?? '-'),
                      _DetailRow(label: 'Address', value: worker.address ?? '-'),
                      _DetailRow(label: 'Aadhaar / ID', value: worker.aadhaar ?? '-'),
                      _DetailRow(label: 'Emergency Contact', value: worker.emergencyContact ?? '-'),
                      _DetailRow(label: 'Blood Group', value: worker.bloodGroup ?? '-'),
                      _DetailRow(
                        label: 'Daily Wage',
                        value: NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(worker.dailyWage),
                      ),
                      _DetailRow(
                        label: 'Overtime Rate',
                        value: NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(worker.overtimeRate),
                      ),
                      _DetailRow(label: 'Joined On', value: DateFormat('dd MMMM yyyy').format(worker.joinedOn)),
                      if (worker.notes != null && worker.notes!.isNotEmpty)
                        _DetailRow(label: 'Notes', value: worker.notes!),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(width: 150, child: Text(label, style: const TextStyle(color: AppColors.muted))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Financial Summary Card
// ---------------------------------------------------------------------------

class _WorkerFinancialSummaryCard extends ConsumerWidget {
  const _WorkerFinancialSummaryCard({required this.workerId});
  final int workerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<WorkerFinancialSummary> summaryAsync = ref.watch(workerFinancialSummaryProvider(workerId));

    return summaryAsync.when(
      loading: () => const SizedBox(
        height: 84,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (error, _) => Text('Could not load financial summary: $error', style: const TextStyle(color: AppColors.muted)),
      data: (summary) {
        final bool owed = summary.remainingBalance >= 0;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: _FinancialStat(
                  label: 'Total Earned',
                  value: _financialCurrency.format(summary.totalEarned),
                  color: const Color(0xFF21C77A),
                ),
              ),
              Container(width: 1, height: 44, color: AppColors.border),
              Expanded(
                child: _FinancialStat(
                  label: 'Total Paid / Advance',
                  value: _financialCurrency.format(summary.totalPaid),
                  color: const Color(0xFFE0A73C),
                ),
              ),
              Container(width: 1, height: 44, color: AppColors.border),
              Expanded(
                child: _FinancialStat(
                  label: owed ? 'Remaining Balance' : 'Overpaid',
                  value: _financialCurrency.format(summary.remainingBalance.abs()),
                  color: owed ? AppColors.blue : Colors.redAccent,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FinancialStat extends StatelessWidget {
  const _FinancialStat({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w800)),
      ],
    );
  }
}
