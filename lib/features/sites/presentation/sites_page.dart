import 'package:aks_workertrack/features/sites/presentation/providers/site_provider.dart';
import 'package:aks_workertrack/features/workers/presentation/providers/worker_provider.dart';
import 'package:aks_workertrack/models/site.dart';
import 'package:aks_workertrack/models/worker.dart';
import 'package:aks_workertrack/shared/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class SitesPage extends ConsumerWidget {
  const SitesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SiteState state = ref.watch(siteProvider);

    return AppShell(
      title: 'Sites',
      actions: <Widget>[
        FilledButton.icon(
          onPressed: () => _openForm(context, ref),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add Site'),
        ),
      ],
      body: state.isLoading && state.sites.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : state.sites.isEmpty
              ? const Center(child: Text('No sites yet.', style: TextStyle(color: AppColors.muted)))
              : GridView.builder(
                  padding: const EdgeInsets.all(20),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 360,
                    mainAxisExtent: 210,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  itemCount: state.sites.length,
                  itemBuilder: (context, index) {
                    final SiteWithWorkerCount item = state.sites[index];
                    return _SiteCard(
                      item: item,
                      onEdit: () => _openForm(context, ref, existing: item.site),
                      onAssign: () => _openAssignDialog(context, item.site),
                      onDelete: () => _confirmDelete(context, ref, item.site),
                    );
                  },
                ),
    );
  }

  Future<void> _openForm(BuildContext context, WidgetRef ref, {Site? existing}) async {
    final SiteInput? input = await showDialog<SiteInput>(
      context: context,
      builder: (context) => _SiteFormDialog(existing: existing),
    );
    if (input == null) return;

    final SiteNotifier notifier = ref.read(siteProvider.notifier);
    final bool ok = existing == null
        ? await notifier.addSite(input)
        : await notifier.updateSite(existing.id, input);

    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(siteProvider).errorMessage ?? 'Could not save site.')),
      );
    }
  }

  Future<void> _openAssignDialog(BuildContext context, Site site) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _AssignWorkersDialog(site: site),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Site site) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete site?'),
        content: Text('This removes ${site.name} and all its worker assignments. This cannot be undone.'),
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
      await ref.read(siteProvider.notifier).deleteSite(site.id);
    }
  }
}

class _SiteCard extends StatelessWidget {
  const _SiteCard({required this.item, required this.onEdit, required this.onAssign, required this.onDelete});
  final SiteWithWorkerCount item;
  final VoidCallback onEdit;
  final VoidCallback onAssign;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final Site site = item.site;
    return Container(
      padding: const EdgeInsets.all(16),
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
              Expanded(
                child: Text(site.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
              ),
              _SiteStatusBadge(status: site.status),
            ],
          ),
          if (site.clientName != null && site.clientName!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(site.clientName!, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          ],
          const SizedBox(height: 10),
          if (site.address != null && site.address!.isNotEmpty)
            Row(
              children: <Widget>[
                const Icon(Icons.location_on_outlined, size: 15, color: AppColors.muted),
                const SizedBox(width: 4),
                Expanded(child: Text(site.address!, style: const TextStyle(color: AppColors.muted, fontSize: 12), overflow: TextOverflow.ellipsis)),
              ],
            ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              const Icon(Icons.groups_outlined, size: 15, color: AppColors.muted),
              const SizedBox(width: 4),
              Text('${item.workerCount} workers assigned', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ],
          ),
          if (site.startDate != null) ...<Widget>[
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.muted),
                const SizedBox(width: 4),
                Text(
                  site.endDate != null
                      ? '${DateFormat('dd MMM yy').format(site.startDate!)} - ${DateFormat('dd MMM yy').format(site.endDate!)}'
                      : 'Since ${DateFormat('dd MMM yy').format(site.startDate!)}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ],
          const Spacer(),
          Row(
            children: <Widget>[
              TextButton.icon(
                onPressed: onAssign,
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                label: const Text('Assign'),
              ),
              const Spacer(),
              IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: onEdit),
              IconButton(icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent), onPressed: onDelete),
            ],
          ),
        ],
      ),
    );
  }
}

class _SiteStatusBadge extends StatelessWidget {
  const _SiteStatusBadge({required this.status});
  final SiteStatus status;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (status) {
      SiteStatus.active => const Color(0xFF21C77A),
      SiteStatus.onHold => const Color(0xFFE0A73C),
      SiteStatus.completed => const Color(0xFF8592A6),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: .16), borderRadius: BorderRadius.circular(20)),
      child: Text(status.label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11)),
    );
  }
}

// ---------------------------------------------------------------------------
// Add / Edit Form
// ---------------------------------------------------------------------------

class _SiteFormDialog extends StatefulWidget {
  const _SiteFormDialog({this.existing});
  final Site? existing;

  @override
  State<_SiteFormDialog> createState() => _SiteFormDialogState();
}

class _SiteFormDialogState extends State<_SiteFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _clientController;
  late final TextEditingController _addressController;
  late final TextEditingController _descriptionController;
  late SiteStatus _status;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    final Site? s = widget.existing;
    _nameController = TextEditingController(text: s?.name ?? '');
    _clientController = TextEditingController(text: s?.clientName ?? '');
    _addressController = TextEditingController(text: s?.address ?? '');
    _descriptionController = TextEditingController(text: s?.description ?? '');
    _status = s?.status ?? SiteStatus.active;
    _startDate = s?.startDate;
    _endDate = s?.endDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _clientController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Site' : 'Add Site'),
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
                  decoration: const InputDecoration(labelText: 'Site Name *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a site name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _clientController,
                  decoration: const InputDecoration(labelText: 'Client Name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(labelText: 'Address'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<SiteStatus>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: SiteStatus.values
                      .map((s) => DropdownMenuItem<SiteStatus>(value: s, child: Text(s.label)))
                      .toList(),
                  onChanged: (value) => setState(() => _status = value ?? SiteStatus.active),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(child: _DatePickerField(label: 'Start Date', date: _startDate, onChanged: (d) => setState(() => _startDate = d))),
                    const SizedBox(width: 12),
                    Expanded(child: _DatePickerField(label: 'End Date', date: _endDate, onChanged: (d) => setState(() => _endDate = d))),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: Text(isEdit ? 'Save Changes' : 'Add Site')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(SiteInput(
      name: _nameController.text.trim(),
      status: _status,
      clientName: _clientController.text,
      address: _addressController.text,
      startDate: _startDate,
      endDate: _endDate,
      description: _descriptionController.text,
    ));
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({required this.label, required this.date, required this.onChanged});
  final String label;
  final DateTime? date;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final DateTime? picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime(2015),
          lastDate: DateTime(2035),
        );
        if (picked != null) onChanged(picked);
      },
      onLongPress: () => onChanged(null),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Text(date != null ? DateFormat('dd MMM yyyy').format(date!) : '—'),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Assign Workers Dialog
// ---------------------------------------------------------------------------

class _AssignWorkersDialog extends ConsumerWidget {
  const _AssignWorkersDialog({required this.site});
  final Site site;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final WorkerState workerState = ref.watch(workerProvider);
    final AsyncValue<List<Worker>> assignedAsync = ref.watch(siteAssignedWorkersProvider(site.id));

    return AlertDialog(
      title: Text('Assign Workers - ${site.name}'),
      content: SizedBox(
        width: 380,
        height: 420,
        child: assignedAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Could not load: $error')),
          data: (assignedWorkers) {
            final Set<int> assignedIds = assignedWorkers.map((w) => w.id).toSet();
            final List<Worker> activeWorkers = workerState.workers.where((w) => !w.isArchived).toList();

            return ListView.builder(
              itemCount: activeWorkers.length,
              itemBuilder: (context, index) {
                final Worker worker = activeWorkers[index];
                final bool isAssigned = assignedIds.contains(worker.id);
                return CheckboxListTile(
                  value: isAssigned,
                  title: Text(worker.name),
                  subtitle: Text(worker.workerCode, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  onChanged: (checked) async {
                    final repo = ref.read(siteRepositoryProvider);
                    if (checked == true) {
                      await repo.assignWorker(site.id, worker.id);
                    } else {
                      await repo.unassignWorker(site.id, worker.id);
                    }
                    ref.invalidate(siteAssignedWorkersProvider(site.id));
                    ref.read(siteProvider.notifier).refresh();
                  },
                );
              },
            );
          },
        ),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
      ],
    );
  }
}
