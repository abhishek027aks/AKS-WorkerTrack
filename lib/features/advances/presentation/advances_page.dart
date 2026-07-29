import 'package:aks_workertrack/features/advances/presentation/providers/advance_provider.dart';
import 'package:aks_workertrack/features/workers/presentation/providers/worker_provider.dart';
import 'package:aks_workertrack/models/advance.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:aks_workertrack/shared/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

class AdvancesPage extends ConsumerWidget {
  const AdvancesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AdvanceState state = ref.watch(advanceProvider);
    final WorkerState workerState = ref.watch(workerProvider);

    return AppShell(
      title: 'Advances',
      actions: <Widget>[
        FilledButton.icon(
          onPressed: () => _openForm(context, ref),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add Advance'),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                SizedBox(
                  width: 260,
                  child: DropdownButtonFormField<int?>(
                    initialValue: state.workerFilter,
                    decoration: const InputDecoration(labelText: 'Filter by worker', isDense: true),
                    items: <DropdownMenuItem<int?>>[
                      const DropdownMenuItem<int?>(value: null, child: Text('All Workers')),
                      ...workerState.workers.map((Worker w) => DropdownMenuItem<int?>(value: w.id, child: Text('${w.name} (${w.workerCode})'))),
                    ],
                    onChanged: (id) => ref.read(advanceProvider.notifier).filterByWorker(id),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.panel,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text('Total: ${_currency.format(state.total)}', style: const TextStyle(fontWeight: FontWeight.w700)),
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
                  TextButton(onPressed: () => ref.read(advanceProvider.notifier).refresh(), child: const Text('Dismiss')),
                ],
              ),
            ),
          Expanded(
            child: state.isLoading && state.advances.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.advances.isEmpty
                    ? const Center(child: Text('No advances recorded yet.', style: TextStyle(color: AppColors.muted)))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        itemCount: state.advances.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final AdvanceWithWorker item = state.advances[index];
                          return _AdvanceRow(
                            item: item,
                            onEdit: () => _openForm(context, ref, existing: item),
                            onDelete: () => _confirmDelete(context, ref, item),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _openForm(BuildContext context, WidgetRef ref, {AdvanceWithWorker? existing}) async {
    final AdvanceInput? input = await showDialog<AdvanceInput>(
      context: context,
      builder: (context) => _AdvanceFormDialog(existing: existing),
    );
    if (input == null) return;

    final AdvanceNotifier notifier = ref.read(advanceProvider.notifier);
    final bool ok = existing == null
        ? await notifier.addAdvance(input)
        : await notifier.updateAdvance(existing.id, input);

    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(advanceProvider).errorMessage ?? 'Could not save.')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, AdvanceWithWorker item) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete advance?'),
        content: Text('Delete the ${_currency.format(item.amount)} advance given to ${item.workerName}?'),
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
      await ref.read(advanceProvider.notifier).deleteAdvance(item.id);
    }
  }
}

class _AdvanceRow extends StatelessWidget {
  const _AdvanceRow({required this.item, required this.onEdit, required this.onDelete});
  final AdvanceWithWorker item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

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
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(item.workerName, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(item.workerCode, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          Expanded(
            child: Text(DateFormat('dd MMM yyyy').format(item.date), style: const TextStyle(color: AppColors.muted)),
          ),
          Expanded(
            flex: 2,
            child: Text(item.reason?.isNotEmpty == true ? item.reason! : '—', style: const TextStyle(color: AppColors.muted)),
          ),
          SizedBox(
            width: 110,
            child: Text(_currency.format(item.amount), style: const TextStyle(fontWeight: FontWeight.w700), textAlign: TextAlign.right),
          ),
          IconButton(icon: const Icon(Icons.edit_outlined, size: 19), onPressed: onEdit),
          IconButton(icon: const Icon(Icons.delete_outline, size: 19, color: Colors.redAccent), onPressed: onDelete),
        ],
      ),
    );
  }
}

class _AdvanceFormDialog extends StatefulWidget {
  const _AdvanceFormDialog({this.existing});
  final AdvanceWithWorker? existing;

  @override
  State<_AdvanceFormDialog> createState() => _AdvanceFormDialogState();
}

class _AdvanceFormDialogState extends State<_AdvanceFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _reasonController;
  late final TextEditingController _notesController;
  int? _workerId;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final AdvanceWithWorker? e = widget.existing;
    _amountController = TextEditingController(text: e != null ? e.amount.toStringAsFixed(0) : '');
    _reasonController = TextEditingController(text: e?.reason ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _workerId = e?.workerId;
    _date = e?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final WorkerState workerState = ProviderScope.containerOf(context).read(workerProvider);
    final bool isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Advance' : 'Add Advance'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                DropdownButtonFormField<int>(
                  initialValue: _workerId,
                  decoration: const InputDecoration(labelText: 'Worker *'),
                  items: workerState.workers
                      .map((Worker w) => DropdownMenuItem<int>(value: w.id, child: Text('${w.name} (${w.workerCode})')))
                      .toList(),
                  onChanged: (id) => setState(() => _workerId = id),
                  validator: (value) => value == null ? 'Select a worker' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount (Rs) *'),
                  validator: (value) {
                    final double? amount = double.tryParse(value ?? '');
                    return (amount != null && amount > 0) ? null : 'Enter a valid amount';
                  },
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Date'),
                    child: Text(DateFormat('dd MMMM yyyy').format(_date)),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _reasonController,
                  decoration: const InputDecoration(labelText: 'Reason'),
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
        FilledButton(onPressed: _submit, child: Text(isEdit ? 'Save Changes' : 'Add Advance')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(AdvanceInput(
      workerId: _workerId!,
      date: _date,
      amount: double.tryParse(_amountController.text) ?? 0,
      reason: _reasonController.text,
      notes: _notesController.text,
    ));
  }
}
