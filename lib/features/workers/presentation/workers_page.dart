import 'dart:io';

import 'package:aks_workertrack/models/worker.dart';
import 'package:aks_workertrack/providers/worker_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class WorkersPage extends ConsumerStatefulWidget {
  const WorkersPage({super.key});
  @override
  ConsumerState<WorkersPage> createState() => _WorkersPageState();
}

class _WorkersPageState extends ConsumerState<WorkersPage> {
  String _query = '';
  WorkerStatus _status = WorkerStatus.active;
  WorkerFilter get _filter => WorkerFilter(query: _query, status: _status);

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(workersProvider(_filter));
    return Scaffold(
      appBar: AppBar(leading: IconButton(onPressed: () => context.go('/'), icon: const Icon(Icons.arrow_back)), title: const Text('Workers'), actions: <Widget>[IconButton(onPressed: () => ref.invalidate(workersProvider), icon: const Icon(Icons.refresh))]),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _showForm(context), icon: const Icon(Icons.person_add_alt_1), label: const Text('Add Worker')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Text('Worker Management', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          Row(children: <Widget>[
            Expanded(child: TextField(onChanged: (String value) => setState(() => _query = value), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search by name, Worker ID, or mobile'))),
            const SizedBox(width: 14),
            DropdownButton<WorkerStatus>(value: _status, items: const <DropdownMenuItem<WorkerStatus>>[DropdownMenuItem(value: WorkerStatus.active, child: Text('Active')), DropdownMenuItem(value: WorkerStatus.archived, child: Text('Archived')), DropdownMenuItem(value: WorkerStatus.all, child: Text('All workers'))], onChanged: (WorkerStatus? value) { if (value != null) setState(() => _status = value); }),
          ]),
          const SizedBox(height: 18),
          Expanded(child: result.when(loading: () => const Center(child: CircularProgressIndicator()), error: (Object error, StackTrace stackTrace) => Center(child: Text('Could not load workers: $error')), data: (List<Worker> workers) {
            if (workers.isEmpty) return const _EmptyWorkers();
            return ListView.separated(itemCount: workers.length, separatorBuilder: (_, int index) => const SizedBox(height: 8), itemBuilder: (BuildContext context, int index) => _WorkerRow(worker: workers[index], onEdit: () => _showForm(context, worker: workers[index])));
          })),
        ]),
      ),
    );
  }

  Future<void> _showForm(BuildContext context, {Worker? worker}) async {
    final saved = await showDialog<bool>(context: context, builder: (_) => _WorkerFormDialog(worker: worker));
    if (saved == true && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(worker == null ? 'Worker added.' : 'Worker updated.')));
  }
}

class _WorkerRow extends ConsumerWidget {
  const _WorkerRow({required this.worker, required this.onEdit});
  final Worker worker;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(child: ListTile(
    onTap: () => context.go('/workers/${worker.id}'),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
    leading: _WorkerAvatar(worker: worker),
    title: Text(worker.name, style: const TextStyle(fontWeight: FontWeight.w700)),
    subtitle: Text('${worker.workerCode}  •  ${worker.mobile ?? 'No mobile'}\nDaily wage: ${NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(worker.dailyWage)}'),
    isThreeLine: true,
    trailing: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
      _StatusBadge(archived: worker.isArchived),
      IconButton(onPressed: onEdit, tooltip: 'Edit worker', icon: const Icon(Icons.edit_outlined)),
      PopupMenuButton<String>(onSelected: (String action) => _action(context, ref, action), itemBuilder: (_) => <PopupMenuEntry<String>>[
        PopupMenuItem(value: worker.isArchived ? 'restore' : 'archive', child: Text(worker.isArchived ? 'Restore worker' : 'Archive worker')),
        const PopupMenuItem(value: 'delete', child: Text('Delete worker')),
      ]),
    ]),
  ));

  Future<void> _action(BuildContext context, WidgetRef ref, String action) async {
    try {
      if (action == 'delete') {
        final bool? confirmed = await showDialog<bool>(context: context, builder: (BuildContext context) => AlertDialog(title: const Text('Delete worker?'), content: Text('${worker.name} and all linked records will be permanently deleted.'), actions: <Widget>[TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete'))]));
        if (confirmed == true) await ref.read(workerActionsProvider).delete(worker);
      } else if (action == 'archive') { await ref.read(workerActionsProvider).archive(worker.id); } else { await ref.read(workerActionsProvider).restore(worker.id); }
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Worker updated.')));
    } on Object catch (error) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Action failed: $error'))); }
  }
}

class WorkerDetailsPage extends ConsumerWidget {
  const WorkerDetailsPage({super.key, required this.workerId});
  final int workerId;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(appBar: AppBar(leading: IconButton(onPressed: () => context.go('/workers'), icon: const Icon(Icons.arrow_back)), title: const Text('Worker Details')), body: ref.watch(workerProvider(workerId)).when(loading: () => const Center(child: CircularProgressIndicator()), error: (Object error, StackTrace stackTrace) => Center(child: Text('Could not load worker: $error')), data: (Worker? worker) {
    if (worker == null) return const Center(child: Text('Worker not found.'));
    return ListView(padding: const EdgeInsets.all(28), children: <Widget>[
      Row(children: <Widget>[_WorkerAvatar(worker: worker, radius: 48), const SizedBox(width: 18), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[Text(worker.name, style: Theme.of(context).textTheme.headlineSmall), Text(worker.workerCode), const SizedBox(height: 7), _StatusBadge(archived: worker.isArchived)])), FilledButton.icon(onPressed: () async { final bool? saved = await showDialog<bool>(context: context, builder: (_) => _WorkerFormDialog(worker: worker)); if (saved == true) ref.invalidate(workerProvider(workerId)); }, icon: const Icon(Icons.edit), label: const Text('Edit'))]),
      const SizedBox(height: 28),
      _InfoCard(title: 'Contact & Profile', values: <String, String>{'Mobile': worker.mobile ?? '—', 'Address': worker.address ?? '—', 'Aadhaar': worker.aadhaar ?? '—', 'Emergency Contact': worker.emergencyContact ?? '—', 'Blood Group': worker.bloodGroup ?? '—'}),
      const SizedBox(height: 14),
      _InfoCard(title: 'Employment', values: <String, String>{'Join Date': worker.joinedOn, 'Daily Wage': NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(worker.dailyWage), 'Overtime Rate': NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(worker.overtimeRate), 'Notes': worker.notes ?? '—'}),
    ]);
  }));
}

class _WorkerFormDialog extends ConsumerStatefulWidget {
  const _WorkerFormDialog({this.worker});
  final Worker? worker;
  @override
  ConsumerState<_WorkerFormDialog> createState() => _WorkerFormDialogState();
}

class _WorkerFormDialogState extends ConsumerState<_WorkerFormDialog> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _name, _mobile, _address, _aadhaar, _emergency, _blood, _join, _wage, _overtime, _notes;
  String? _photoPath;
  bool _saving = false;
  @override
  void initState() { super.initState(); final w = widget.worker; _name = TextEditingController(text: w?.name); _mobile = TextEditingController(text: w?.mobile); _address = TextEditingController(text: w?.address); _aadhaar = TextEditingController(text: w?.aadhaar); _emergency = TextEditingController(text: w?.emergencyContact); _blood = TextEditingController(text: w?.bloodGroup); _join = TextEditingController(text: w?.joinedOn ?? DateFormat('yyyy-MM-dd').format(DateTime.now())); _wage = TextEditingController(text: w?.dailyWage.toString() ?? ''); _overtime = TextEditingController(text: w?.overtimeRate.toString() ?? ''); _notes = TextEditingController(text: w?.notes); _photoPath = w?.photoPath; }
  @override
  void dispose() { for (final c in <TextEditingController>[_name, _mobile, _address, _aadhaar, _emergency, _blood, _join, _wage, _overtime, _notes]) { c.dispose(); } super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.worker == null ? 'Add Worker' : 'Edit Worker'),
    content: SizedBox(width: 720, child: Form(key: _key, child: SingleChildScrollView(child: Column(children: <Widget>[
      Align(alignment: Alignment.centerLeft, child: Row(children: <Widget>[_WorkerAvatar(path: _photoPath, name: _name.text, radius: 34), const SizedBox(width: 12), OutlinedButton.icon(onPressed: _pickPhoto, icon: const Icon(Icons.photo_outlined), label: const Text('Select photo'))])),
      const SizedBox(height: 18),
      _Field(controller: _name, label: 'Full name', requiredValue: true), _Field(controller: _mobile, label: 'Mobile number', keyboard: TextInputType.phone, validator: (String? value) { final v = value?.trim() ?? ''; return v.isNotEmpty && !RegExp(r'^\d{10}$').hasMatch(v) ? 'Enter a valid 10-digit mobile number.' : null; }),
      _Field(controller: _address, label: 'Address', lines: 2), _Field(controller: _aadhaar, label: 'Aadhaar (optional)', keyboard: TextInputType.number, validator: (String? value) { final v = value?.replaceAll(' ', '') ?? ''; return v.isNotEmpty && !RegExp(r'^\d{12}$').hasMatch(v) ? 'Enter a valid 12-digit Aadhaar number.' : null; }),
      _Field(controller: _emergency, label: 'Emergency contact'), _Field(controller: _blood, label: 'Blood group (optional)'), _Field(controller: _join, label: 'Join date (YYYY-MM-DD)', requiredValue: true, validator: (String? value) => DateTime.tryParse(value ?? '') == null ? 'Use YYYY-MM-DD.' : null),
      _Field(controller: _wage, label: 'Daily wage', requiredValue: true, keyboard: const TextInputType.numberWithOptions(decimal: true), validator: _nonNegative), _Field(controller: _overtime, label: 'Overtime rate', requiredValue: true, keyboard: const TextInputType.numberWithOptions(decimal: true), validator: _nonNegative), _Field(controller: _notes, label: 'Notes', lines: 2),
    ])))),
    actions: <Widget>[TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving...' : 'Save Worker'))],
  );
  String? _nonNegative(String? value) { final n = double.tryParse(value ?? ''); return n == null || n < 0 ? 'Enter a valid amount.' : null; }
  Future<void> _pickPhoto() async { try { final path = await ref.read(workerActionsProvider).selectPhoto(); if (path != null && mounted) setState(() => _photoPath = path); } on Object catch (error) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not select photo: $error'))); } }
  Future<void> _save() async { if (!_key.currentState!.validate()) return; setState(() => _saving = true); try { final input = WorkerInput(name: _name.text, mobile: _mobile.text, address: _address.text, aadhaar: _aadhaar.text, emergencyContact: _emergency.text, bloodGroup: _blood.text, photoPath: _photoPath, joinedOn: _join.text, dailyWage: double.parse(_wage.text), overtimeRate: double.parse(_overtime.text), notes: _notes.text); if (widget.worker == null) { await ref.read(workerActionsProvider).add(input); } else { await ref.read(workerActionsProvider).update(widget.worker!, input); } if (mounted) Navigator.pop(context, true); } on Object catch (error) { if (mounted) { setState(() => _saving = false); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save worker: $error'))); } } }
}

class _Field extends StatelessWidget { const _Field({required this.controller, required this.label, this.requiredValue = false, this.lines = 1, this.keyboard, this.validator}); final TextEditingController controller; final String label; final bool requiredValue; final int lines; final TextInputType? keyboard; final String? Function(String?)? validator; @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(controller: controller, maxLines: lines, keyboardType: keyboard, decoration: InputDecoration(labelText: label), validator: validator ?? (requiredValue ? (String? value) => (value?.trim().isEmpty ?? true) ? '$label is required.' : null : null))); }
class _WorkerAvatar extends StatelessWidget { const _WorkerAvatar({this.worker, this.path, this.name, this.radius = 25}); final Worker? worker; final String? path, name; final double radius; @override Widget build(BuildContext context) { final imagePath = worker?.photoPath ?? path; final displayName = worker?.name ?? name ?? ''; return CircleAvatar(radius: radius, backgroundColor: const Color(0xFF284A6B), backgroundImage: imagePath != null && File(imagePath).existsSync() ? FileImage(File(imagePath)) : null, child: imagePath == null || !File(imagePath).existsSync() ? Text(displayName.isEmpty ? '?' : displayName[0].toUpperCase(), style: TextStyle(fontSize: radius, color: Colors.white, fontWeight: FontWeight.w700)) : null); } }
class _StatusBadge extends StatelessWidget { const _StatusBadge({required this.archived}); final bool archived; @override Widget build(BuildContext context) => Chip(label: Text(archived ? 'Archived' : 'Active'), labelStyle: TextStyle(color: archived ? Colors.orange : Colors.green, fontWeight: FontWeight.w700), visualDensity: VisualDensity.compact); }
class _EmptyWorkers extends StatelessWidget { const _EmptyWorkers(); @override Widget build(BuildContext context) => const Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[Icon(Icons.groups_outlined, size: 56), SizedBox(height: 12), Text('No workers found.'), SizedBox(height: 4), Text('Add a worker to begin tracking your workforce.') ])); }
class _InfoCard extends StatelessWidget { const _InfoCard({required this.title, required this.values}); final String title; final Map<String, String> values; @override Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[Text(title, style: Theme.of(context).textTheme.titleLarge), const SizedBox(height: 12), ...values.entries.map((entry) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[SizedBox(width: 160, child: Text(entry.key)), Expanded(child: Text(entry.value))]))) ]))); }
