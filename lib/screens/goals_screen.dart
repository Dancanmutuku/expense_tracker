import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/financial_goal.dart';
import '../providers/expense_provider.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Financial goals')),
      body: provider.goals.isEmpty
          ? const Center(child: Text('Create a goal to give your savings a direction.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.goals.length,
              itemBuilder: (context, index) {
                final goal = provider.goals[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(goal.title, style: Theme.of(context).textTheme.titleMedium)),
                        IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => provider.deleteGoal(goal.id)),
                      ]),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: goal.progress, minHeight: 10),
                      const SizedBox(height: 8),
                      Text('KSh ${goal.savedAmount.toStringAsFixed(0)} of KSh ${goal.targetAmount.toStringAsFixed(0)} (${(goal.progress * 100).toStringAsFixed(0)}%)'),
                      if (goal.targetDate != null) Text('Target: ${goal.targetDate!.toLocal().toString().split(' ').first}'),
                    ]),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showGoalDialog(context, provider),
        icon: const Icon(Icons.flag_outlined),
        label: const Text('Add goal'),
      ),
    );
  }

  static void _showGoalDialog(BuildContext context, ExpenseProvider provider) {
    final title = TextEditingController();
    final amount = TextEditingController();
    final saved = TextEditingController(text: '0');
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New financial goal'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Goal name')),
          TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Target amount (KSh)')),
          TextField(controller: saved, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Already saved (KSh)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            final target = double.tryParse(amount.text);
            final current = double.tryParse(saved.text) ?? 0;
            if (title.text.trim().isNotEmpty && target != null && target > 0) {
              provider.saveGoal(FinancialGoal(id: const Uuid().v4(), title: title.text.trim(), targetAmount: target, savedAmount: current));
              Navigator.pop(dialogContext);
            }
          }, child: const Text('Save')),
        ],
      ),
    );
  }
}
