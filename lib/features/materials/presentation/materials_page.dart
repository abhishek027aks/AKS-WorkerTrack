import 'package:aks_workertrack/features/materials/presentation/providers/material_provider.dart';
import 'package:aks_workertrack/features/sites/presentation/providers/site_provider.dart';
import 'package:aks_workertrack/features/workers/presentation/providers/worker_provider.dart';
import 'package:aks_workertrack/models/material_issue.dart';
import 'package:aks_workertrack/models/site.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:aks_workertrack/shared/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class MaterialsPage extends ConsumerWidget {
  const MaterialsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MaterialIssueState state = ref.watch(materialProvider);
    final SiteState siteState = ref.watch(siteProvider);

    return AppShell(
      title: 'Materials',
      actions: <Widget>[
        FilledButton.icon(
          onPressed: () => _openForm(context, ref),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Issue Material'),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: SizedBox(
              width: 260,
              child: DropdownButtonFormField<int?>(
                initialValue: state.siteFilter,
                decoration: const InputDecoration(labelText: 'Filter by site', isDense: true),
                items: <DropdownMenuItem<int?>>[
                  const DropdownMenuItem<int?>(value: null, child: Text('All Sites')),
                  ...siteState.sites.map((s) => DropdownMenuItem<int?>(value: s.site.id, child: Text(s.site.name))),
                ],
                onChanged: (id) => ref.read(materialProvider.notifier).filterBySite(id),
              ),
            ),
          ),
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: MaterialBanner(
                backgroundColor: const Color(0xFF3A1B1F),
                content: Text(state.errorMessage!, style: const TextStyle(color: Colors.white)),
                actions: <Widget>[TextButton(onPressed: () => ref.read(materialProvider.notifier).refresh(), child: const Text('Dismiss'))],
              ),
            ),
          Expanded(
            child: state.isLoading && state.issues.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.issues.isEmpty
                    ? const Center(child: Text('No materials issued yet.', style: TextStyle(color: AppColors.muted)))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        itemCount: state.issues.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final MaterialIssueWithNames item = state.issues[index];
                          return _MaterialRow(
                            item: item,
                            onEdit: () => _openForm(context, ref, existing: item),
                            onMarkReturned: item.status == MaterialStatus.issued ? () => ref.read(materialProvider.notifier).markReturned(item.id) : null,
                            onDelete: () => _confirmDelete(context, ref, item),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _openForm(BuildContext context, WidgetRef ref, {MaterialIssueWithNames? existing}) async {
    final MaterialIssueInput? input = await showDialog<MaterialIssueInput>(
      context: context,
      builder: (context) => _MaterialFormDialog(existing: existing),
    );
    if (input == null) return;

    final MaterialNotifier notifier = ref.read(materialProvider.notifier);
    final bool ok = existing == null
        ? await notifier.addIssue(input)
        : await notifier.updateIssue(existing.id, input);

    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(materialProvider).errorMessage ?? 'Could not save.')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, MaterialIssueWithNames item) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete material entry?'),
        content: Text('Delete "${item.materialName}" issue record?'),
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
      await ref.read(materialProvider.notifier).deleteIssue(item.id);
    }
  }
}

class _MaterialRow extends StatelessWidget {
  const _MaterialRow({required this.item, required this.onEdit, required this.onDelete, this.onMarkReturned});
  final MaterialIssueWithNames item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onMarkReturned;

  @override
  Widget build(BuildContext context) {
    final bool returned = item.status == MaterialStatus.returned;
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
                Text(item.materialName, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(item.siteName ?? 'No site', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          Expanded(
            child: Text(item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 2), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(child: Text(DateFormat('dd MMM yy').format(item.issueDate), style: const TextStyle(color: AppColors.muted))),
          Expanded(child: Text(item.workerName ?? '—', style: const TextStyle(color: AppColors.muted))),
          SizedBox(
            width: 96,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: (returned ? const Color(0xFF21C77A) : const Color(0xFFE0A73C)).withValues(alpha: .16),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(
                item.status.label,
                style: TextStyle(color: returned ? const Color(0xFF21C77A) : const Color(0xFFE0A73C), fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
          ),
          if (onMarkReturned != null)
            IconButton(tooltip: 'Mark returned', icon: const Icon(Icons.assignment_returned_outlined, size: 19), onPressed: onMarkReturned),
          IconButton(icon: const Icon(Icons.edit_outlined, size: 19), onPressed: onEdit),
          IconButton(icon: const Icon(Icons.delete_outline, size: 19, color: Colors.redAccent), onPressed: onDelete),
        ],
      ),
    );
  }
}

class _MaterialFormDialog extends ConsumerStatefulWidget {
  const _MaterialFormDialog({this.existing});
  final MaterialIssueWithNames? existing;

  @override
  ConsumerState<_MaterialFormDialog> createState() => _MaterialFormDialogState();
}

class _MaterialFormDialogState extends ConsumerState<_MaterialFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _notesController;
  int? _workerId;
  int? _siteId;
  late DateTime _issueDate;
  late MaterialStatus _status;

  @override
  void initState() {
    super.initState();
    final MaterialIssueWithNames? e = widget.existing;
    _nameController = TextEditingController(text: e?.materialName ?? '');
    _quantityController = TextEditingController(text: e != null ? e.quantity.toStringAsFixed(e.quantity % 1 == 0 ? 0 : 2) : '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _workerId = e?.workerId;
    _siteId = e?.siteId;
    _issueDate = e?.issueDate ?? DateTime.now();
    _status = e?.status ?? MaterialStatus.issued;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final WorkerState workerState = ref.watch(workerProvider);
    final SiteState siteState = ref.watch(siteProvider);
    final bool isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Material Entry' : 'Issue Material'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Material Name *', hintText: 'e.g. Cement, Steel, Sand'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a material name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _quantityController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Quantity *', hintText: 'e.g. 100 (bags), 2 (ton)'),
                  validator: (value) {
                    final double? v = double.tryParse(value ?? '');
                    return (v != null && v > 0) ? null : 'Enter a valid quantity';
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: _siteId,
                  decoration: const InputDecoration(labelText: 'Site'),
                  items: <DropdownMenuItem<int?>>[
                    const DropdownMenuItem<int?>(value: null, child: Text('No Site')),
                    ...siteState.sites.map((SiteWithWorkerCount s) => DropdownMenuItem<int?>(value: s.site.id, child: Text(s.site.name))),
                  ],
                  onChanged: (id) => setState(() => _siteId = id),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: _workerId,
                  decoration: const InputDecoration(labelText: 'Issued To (optional worker)'),
                  items: <DropdownMenuItem<int?>>[
                    const DropdownMenuItem<int?>(value: null, child: Text('Not worker-specific')),
                    ...workerState.workers.map((Worker w) => DropdownMenuItem<int?>(value: w.id, child: Text(w.name))),
                  ],
                  onChanged: (id) => setState(() => _workerId = id),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final DateTime? picked = await showDatePicker(context: context, initialDate: _issueDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
                          if (picked != null) setState(() => _issueDate = picked);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Issue Date'),
                          child: Text(DateFormat('dd MMM yyyy').format(_issueDate)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<MaterialStatus>(
                        initialValue: _status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: MaterialStatus.values.map((s) => DropdownMenuItem<MaterialStatus>(value: s, child: Text(s.label))).toList(),
                        onChanged: (value) => setState(() => _status = value ?? MaterialStatus.issued),
                      ),
                    ),
                  ],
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
        FilledButton(onPressed: _submit, child: Text(isEdit ? 'Save Changes' : 'Issue Material')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(MaterialIssueInput(
      workerId: _workerId,
      siteId: _siteId,
      materialName: _nameController.text.trim(),
      quantity: double.tryParse(_quantityController.text) ?? 0,
      issueDate: _issueDate,
      status: _status,
      notes: _notesController.text,
    ));
  }
}
