import 'package:aks_workertrack/features/sites/presentation/providers/site_provider.dart';
import 'package:aks_workertrack/features/work_entries/presentation/providers/work_entry_provider.dart';
import 'package:aks_workertrack/features/workers/presentation/providers/worker_provider.dart';
import 'package:aks_workertrack/models/site.dart';
import 'package:aks_workertrack/models/work_entry.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:aks_workertrack/shared/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

class WorkEntriesPage extends ConsumerWidget {
  const WorkEntriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final WorkEntryState state = ref.watch(workEntryProvider);
    final WorkerState workerState = ref.watch(workerProvider);
    final SiteState siteState = ref.watch(siteProvider);

    return AppShell(
      title: 'Work Entries',
      actions: <Widget>[
        FilledButton.icon(
          onPressed: () => _openForm(context, ref),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add Entry'),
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
                  width: 230,
                  child: DropdownButtonFormField<int?>(
                    initialValue: state.workerFilter,
                    decoration: const InputDecoration(labelText: 'Worker', isDense: true),
                    items: <DropdownMenuItem<int?>>[
                      const DropdownMenuItem<int?>(value: null, child: Text('All Workers')),
                      ...workerState.workers.map((Worker w) => DropdownMenuItem<int?>(value: w.id, child: Text(w.name))),
                    ],
                    onChanged: (id) => ref.read(workEntryProvider.notifier).filterByWorker(id),
                  ),
                ),
                SizedBox(
                  width: 230,
                  child: DropdownButtonFormField<int?>(
                    initialValue: state.siteFilter,
                    decoration: const InputDecoration(labelText: 'Site', isDense: true),
                    items: <DropdownMenuItem<int?>>[
                      const DropdownMenuItem<int?>(value: null, child: Text('All Sites')),
                      ...siteState.sites.map((s) => DropdownMenuItem<int?>(value: s.site.id, child: Text(s.site.name))),
                    ],
                    onChanged: (id) => ref.read(workEntryProvider.notifier).filterBySite(id),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.panel,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text('Total Work Value: ${_currency.format(state.totalValue)}', style: const TextStyle(fontWeight: FontWeight.w700)),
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
                actions: <Widget>[TextButton(onPressed: () => ref.read(workEntryProvider.notifier).refresh(), child: const Text('Dismiss'))],
              ),
            ),
          Expanded(
            child: state.isLoading && state.entries.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.entries.isEmpty
                    ? const Center(child: Text('No work entries yet.', style: TextStyle(color: AppColors.muted)))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        itemCount: state.entries.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final WorkEntryWithNames item = state.entries[index];
                          return _WorkEntryRow(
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

  Future<void> _openForm(BuildContext context, WidgetRef ref, {WorkEntryWithNames? existing}) async {
    final WorkEntryInput? input = await showDialog<WorkEntryInput>(
      context: context,
      builder: (context) => _WorkEntryFormDialog(existing: existing),
    );
    if (input == null) return;

    final WorkEntryNotifier notifier = ref.read(workEntryProvider.notifier);
    final bool ok = existing == null
        ? await notifier.addEntry(input)
        : await notifier.updateEntry(existing.id, input);

    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(workEntryProvider).errorMessage ?? 'Could not save.')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, WorkEntryWithNames item) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete work entry?'),
        content: Text('Delete "${item.description}" for ${item.workerName}?'),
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
      await ref.read(workEntryProvider.notifier).deleteEntry(item.id);
    }
  }
}

class _WorkEntryRow extends StatelessWidget {
  const _WorkEntryRow({required this.item, required this.onEdit, required this.onDelete});
  final WorkEntryWithNames item;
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
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(item.description, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('${item.workerName} - ${item.siteName ?? 'No site'}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          Expanded(child: Text(DateFormat('dd MMM yyyy').format(item.date), style: const TextStyle(color: AppColors.muted))),
          Expanded(child: Text(item.quantity != null ? item.quantity!.toStringAsFixed(item.quantity! % 1 == 0 ? 0 : 2) : '-', textAlign: TextAlign.center)),
          SizedBox(
            width: 110,
            child: Text(_currency.format(item.workValue), style: const TextStyle(fontWeight: FontWeight.w700), textAlign: TextAlign.right),
          ),
          IconButton(icon: const Icon(Icons.edit_outlined, size: 19), onPressed: onEdit),
          IconButton(icon: const Icon(Icons.delete_outline, size: 19, color: Colors.redAccent), onPressed: onDelete),
        ],
      ),
    );
  }
}

class _WorkEntryFormDialog extends ConsumerStatefulWidget {
  const _WorkEntryFormDialog({this.existing});
  final WorkEntryWithNames? existing;

  @override
  ConsumerState<_WorkEntryFormDialog> createState() => _WorkEntryFormDialogState();
}

class _WorkEntryFormDialogState extends ConsumerState<_WorkEntryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _descriptionController;
  late final TextEditingController _quantityController;
  late final TextEditingController _workValueController;
  late final TextEditingController _notesController;
  int? _workerId;
  int? _siteId;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final WorkEntryWithNames? e = widget.existing;
    _descriptionController = TextEditingController(text: e?.description ?? '');
    _quantityController = TextEditingController(text: e?.quantity != null ? e!.quantity!.toStringAsFixed(e.quantity! % 1 == 0 ? 0 : 2) : '');
    _workValueController = TextEditingController(text: e != null ? e.workValue.toStringAsFixed(0) : '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _workerId = e?.workerId;
    _siteId = e?.siteId;
    _date = e?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _quantityController.dispose();
    _workValueController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final WorkerState workerState = ref.watch(workerProvider);
    final SiteState siteState = ref.watch(siteProvider);
    final bool isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Work Entry' : 'Add Work Entry'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                DropdownButtonFormField<int>(
                  initialValue: _workerId,
                  decoration: const InputDecoration(labelText: 'Worker *'),
                  items: workerState.workers.map((Worker w) => DropdownMenuItem<int>(value: w.id, child: Text(w.name))).toList(),
                  onChanged: (id) => setState(() => _workerId = id),
                  validator: (value) => value == null ? 'Select a worker' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: _siteId,
                  decoration: const InputDecoration(labelText: 'Site (optional)'),
                  items: <DropdownMenuItem<int?>>[
                    const DropdownMenuItem<int?>(value: null, child: Text('No Site')),
                    ...siteState.sites.map((SiteWithWorkerCount s) => DropdownMenuItem<int?>(value: s.site.id, child: Text(s.site.name))),
                  ],
                  onChanged: (id) => setState(() => _siteId = id),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Work Description *', hintText: 'e.g. Wall Plaster (50 sq ft)'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a description' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _quantityController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Quantity'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _workValueController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Work Value (Rs) *'),
                        validator: (value) {
                          final double? v = double.tryParse(value ?? '');
                          return (v != null && v >= 0) ? null : 'Enter a valid value';
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final DateTime? picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2030));
                    if (picked != null) setState(() => _date = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Date'),
                    child: Text(DateFormat('dd MMMM yyyy').format(_date)),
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
        FilledButton(onPressed: _submit, child: Text(isEdit ? 'Save Changes' : 'Add Entry')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(WorkEntryInput(
      workerId: _workerId!,
      siteId: _siteId,
      date: _date,
      description: _descriptionController.text.trim(),
      quantity: double.tryParse(_quantityController.text),
      workValue: double.tryParse(_workValueController.text) ?? 0,
      notes: _notesController.text,
    ));
  }
}
