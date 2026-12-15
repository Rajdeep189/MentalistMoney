import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/id_generator.dart';
import 'transfer_repository.dart';

class BeneficiaryManager extends ConsumerStatefulWidget {
  const BeneficiaryManager({super.key});
  @override ConsumerState<BeneficiaryManager> createState() => _BeneficiaryManagerState();
}
class _BeneficiaryManagerState extends ConsumerState<BeneficiaryManager> {
  late Future<List<DemoBeneficiary>> people = loadBeneficiaries(ref);
  void reload() => setState(() => people = loadBeneficiaries(ref));
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Manage contacts'), actions: [IconButton(onPressed: () => edit(), icon: const Icon(Icons.person_add_alt_1))]), body: FutureBuilder<List<DemoBeneficiary>>(future: people, builder: (context, snapshot) { if (snapshot.hasError) return const Center(child: Text('Could not load contacts.')); if (!snapshot.hasData) return const Center(child: CircularProgressIndicator()); if (snapshot.data!.isEmpty) return const Center(child: Text('No saved contacts yet.')); return ListView.builder(itemCount: snapshot.data!.length, itemBuilder: (context, i) { final p = snapshot.data![i]; return ListTile(leading: CircleAvatar(child: Text(p.name.isEmpty ? '?' : p.name[0].toUpperCase())), title: Text(p.name), subtitle: Text(p.isUpi ? p.upiId : '${p.accountNumber} · ${p.routingCode}'), trailing: PopupMenuButton<String>(onSelected: (v) async { if (v == 'edit') await edit(existing: p); else { await deleteBeneficiary(ref, p.id); reload(); } }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))])); }); }));
  Future<void> edit({DemoBeneficiary? existing}) async {
    final name = TextEditingController(text: existing?.name ?? ''), destination = TextEditingController(text: existing == null ? '' : existing.isUpi ? existing.upiId : existing.accountNumber), ifsc = TextEditingController(text: existing != null && !existing.isUpi ? existing.routingCode : '');
    var upi = existing?.isUpi ?? true;
    try {
      final saved = await showDialog<bool>(context: context, builder: (dialog) => StatefulBuilder(builder: (context, update) => AlertDialog(title: Text(existing == null ? 'Add contact' : 'Edit contact'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: name, decoration: const InputDecoration(labelText: 'Recipient name')), SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('UPI / mobile contact'), value: upi, onChanged: (v) => update(() => upi = v)), TextField(controller: destination, decoration: InputDecoration(labelText: upi ? 'UPI ID or mobile number' : 'Account number')), if (!upi) TextField(controller: ifsc, maxLength: 11, decoration: const InputDecoration(labelText: 'IFSC code'))])), actions: [TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Save'))])));
      if (saved != true || !mounted) return;
      final value = destination.text.trim(); final valid = name.text.trim().isNotEmpty && (upi ? (RegExp(r'^[A-Za-z0-9._-]{2,}@[A-Za-z][A-Za-z0-9.-]{1,}$').hasMatch(value) || RegExp(r'^\+?\d{10,13}$').hasMatch(value)) : (RegExp(r'^\d{6,18}$').hasMatch(value) && RegExp(r'^[A-Za-z]{4}0[A-Za-z0-9]{6}$').hasMatch(ifsc.text.trim())));
      if (!valid) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid name and destination.'))); return; }
      final item = DemoBeneficiary(id: existing?.id ?? IdGenerator.create(), name: name.text.trim(), accountNumber: value, bankName: upi ? 'UPI' : 'Bank transfer', routingCode: upi ? 'UPI:$value' : ifsc.text.trim().toUpperCase());
      await saveBeneficiary(ref, item); reload();
    } finally { name.dispose(); destination.dispose(); ifsc.dispose(); }
  }
}
