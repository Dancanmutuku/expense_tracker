import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final provider = context.read<ExpenseProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SwitchListTile.adaptive(title: const Text('Dark mode'), secondary: const Icon(Icons.dark_mode_outlined), value: settings.isDarkMode, onChanged: settings.setDarkMode),
        ListTile(leading: const Icon(Icons.lock_outline), title: const Text('PIN lock'), subtitle: Text(settings.isLocked ? 'Enabled' : 'Not enabled'), onTap: () => _setPin(context, settings)),
        if (!settings.isLocked) ListTile(leading: const Icon(Icons.lock), title: const Text('Lock now'), onTap: settings.lockNow),
        const Divider(),
        ListTile(leading: const Icon(Icons.backup_outlined), title: const Text('Back up data'), subtitle: const Text('Share a JSON backup of transactions and goals'), onTap: () async {
          final backup = provider.createBackup();
          await SharePlus.instance.share(ShareParams(text: backup, subject: 'Expense Tracker backup'));
        }),
        ListTile(leading: const Icon(Icons.restore_outlined), title: const Text('Restore data'), subtitle: const Text('Paste a JSON backup'), onTap: () => _restore(context, provider)),
      ]),
    );
  }

  static void _setPin(BuildContext context, AppSettingsProvider settings) {
    final controller = TextEditingController();
    showDialog(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Set PIN'),
      content: TextField(controller: controller, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '4-8 digit PIN')),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')), FilledButton(onPressed: () { if (controller.text.length >= 4) settings.setPin(controller.text); Navigator.pop(dialogContext); }, child: const Text('Save'))],
    ));
  }

  static void _restore(BuildContext context, ExpenseProvider provider) {
    final controller = TextEditingController();
    showDialog(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Restore backup'),
      content: TextField(controller: controller, maxLines: 8, decoration: const InputDecoration(hintText: '{"expenses": [...]}')),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')), FilledButton(onPressed: () async {
        try { await provider.restoreBackup(controller.text); if (dialogContext.mounted) Navigator.pop(dialogContext); } catch (_) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('That backup is not valid JSON'))); }
      }, child: const Text('Restore'))],
    ));
  }
}
