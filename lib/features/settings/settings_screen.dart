import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/session_provider.dart';

class BankSettingsScreen extends ConsumerStatefulWidget {
  const BankSettingsScreen({super.key});
  @override
  ConsumerState<BankSettingsScreen> createState() => _BankSettingsScreenState();
}
class _BankSettingsScreenState extends ConsumerState<BankSettingsScreen> {
  late final TextEditingController name;
  @override
  void initState() { super.initState(); name = TextEditingController(text: ref.read(themeControllerProvider).bankName); }
  @override
  void dispose() { name.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(themeControllerProvider);
    final controller = ref.read(themeControllerProvider.notifier);
    return Scaffold(appBar: AppBar(title: const Text('Settings')), body: ListView(padding: const EdgeInsets.all(20), children: [
      TextField(controller: name, maxLength: 60, decoration: const InputDecoration(labelText: 'Bank display name', border: OutlineInputBorder()), onSubmitted: controller.setBankName),
      Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => controller.setBankName(name.text), child: const Text('Save name'))),
      const SizedBox(height: 16),
      DropdownButtonFormField<BankStyle>(value: settings.style, decoration: const InputDecoration(labelText: 'Visual style', border: OutlineInputBorder()), items: BankStyle.values.map((e) => DropdownMenuItem(value: e, child: Text(e.label))).toList(), onChanged: (v) { if (v != null) controller.setStyle(v); }),
      const SizedBox(height: 20),
      DropdownButtonFormField<BankAccent>(value: settings.accent, decoration: const InputDecoration(labelText: 'Accent color', border: OutlineInputBorder()), items: BankAccent.values.map((e) => DropdownMenuItem(value: e, child: Row(children: [CircleAvatar(radius: 8, backgroundColor: e.color), const SizedBox(width: 12), Text(e.label)]))).toList(), onChanged: (v) { if (v != null) controller.setAccent(v); }),
      const SizedBox(height: 20),
      DropdownButtonFormField<AppCurrency>(value: settings.currency, decoration: const InputDecoration(labelText: 'Display currency', border: OutlineInputBorder()), items: AppCurrency.values.map((e) => DropdownMenuItem(value: e, child: Text('${e.code} (${e.symbol})'))).toList(), onChanged: (v) { if (v != null) controller.setCurrency(v); }),
      const SizedBox(height: 12),
      Text('Example: ${CurrencyFormatter(settings.currency).format(1245890.5)}'),
      const SizedBox(height: 8),
      const Text('This preference does not convert account balances.'),
      const SizedBox(height: 20),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Show DEMO badge'), subtitle: const Text('Hide for clean screenshots; this remains a simulator.'), value: ref.watch(sessionProvider).showDemo, onChanged: (v) => ref.read(sessionProvider.notifier).setDemo(v)),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Allow overdraft in simulator'), subtitle: const Text('Demo only: allow balances to go below zero.'), value: ref.watch(sessionProvider).allowOverdraft, onChanged: (v) => ref.read(sessionProvider.notifier).setOverdraft(v)),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('MPIN lock on launch'), value: ref.read(sessionProvider.notifier).lockEnabled, onChanged: (v) => _changeLock(v)),
    ]));
  }
  Future<void> _changeLock(bool value) async {
    final pin = TextEditingController();
    final result = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: const Text('Confirm MPIN'), content: TextField(controller: pin, obscureText: true, maxLength: 4, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '4-digit MPIN')), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm'))]));
    if (!mounted || result != true) { pin.dispose(); return; }
    final valid = ref.read(sessionProvider.notifier).verify(pin.text);
    pin.dispose();
    if (!valid) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Incorrect MPIN.'))); return; }
    await ref.read(sessionProvider.notifier).setLock(value);
    if (mounted) setState(() {});
  }

}
