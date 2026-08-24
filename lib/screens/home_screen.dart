import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/expense_provider.dart';
import '../widgets/expense_card.dart';
import '../widgets/expense_chart.dart';
import 'add_expense_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final currency = NumberFormat.currency(symbol: '\$');
    final filteredExpenses = provider.visibleExpenses;
    final chartData = provider.categoryTotalsForMonth(provider.selectedMonth);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Expenses'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () => _exportCsv(context, provider),
            tooltip: 'Export CSV',
          ),
        ],
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: provider.selectedMonth,
                          decoration: const InputDecoration(
                            labelText: 'Month filter',
                            border: OutlineInputBorder(),
                          ),
                          items: provider.monthOptions
                              .map((monthKey) => DropdownMenuItem<String>(
                                  value: monthKey,
                                  child: Text(monthKey == 'all'
                                      ? 'All months'
                                      : _monthLabel(monthKey)),
                                ))
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              provider.setSelectedMonth(value);
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Column(
                            children: [
                              Text(
                                'Total Spent',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                currency.format(provider.totalSpentForMonth(provider.selectedMonth)),
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (chartData.isNotEmpty)
                          SizedBox(
                            height: 180,
                            child: ExpenseChart(data: chartData),
                          ),
                        const SizedBox(height: 16),
                        ...provider.categoryBudgetEntries.map((entry) {
                          final spent = provider.totalSpentByCategory(entry.key, provider.selectedMonth);
                          final limit = entry.value;
                          final progress = limit <= 0 ? 0.0 : (spent / limit).clamp(0.0, 1.0);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(entry.key),
                                    Text('${currency.format(spent)} / ${currency.format(limit)}'),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                LinearProgressIndicator(
                                  value: progress.isFinite ? progress : 0,
                                  minHeight: 8,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ],
                            ),
                          );
                        }),
                        if (provider.categoryBudgetEntries.isEmpty)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () => _showBudgetDialog(context, provider),
                              icon: const Icon(Icons.tune),
                              label: const Text('Set category budgets'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                if (filteredExpenses.isEmpty)
                  const SliverFillRemaining(
                    child: Center(child: Text('No expenses in this month. Add one!')),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => ExpenseCard(
                        expense: filteredExpenses[index],
                        onDelete: () => provider.deleteExpense(filteredExpenses[index].id),
                      ),
                      childCount: filteredExpenses.length,
                    ),
                  ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
    );
  }

  static String _monthLabel(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return monthKey;

    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null) return monthKey;

    return DateFormat.yMMM().format(DateTime(year, month));
  }

  static void _showBudgetDialog(BuildContext context, ExpenseProvider provider) {
    final categoryController = TextEditingController();
    final categories = ['Food', 'Transport', 'Bills', 'Entertainment', 'Shopping', 'Health', 'Other'];
    String selectedCategory = categories.first;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (innerContext, setState) => AlertDialog(
          title: const Text('Set budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                decoration: const InputDecoration(labelText: 'Category'),
                items: categories
                    .map((category) => DropdownMenuItem(value: category, child: Text(category)))
                    .toList(),
                onChanged: (value) => setState(() => selectedCategory = value ?? selectedCategory),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: categoryController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Budget amount'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = double.tryParse(categoryController.text);
                if (value != null) {
                  provider.setCategoryBudget(selectedCategory, value);
                }
                Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _exportCsv(BuildContext context, ExpenseProvider provider) async {
    final header = 'date,category,title,amount,recurring';
    final rows = provider.visibleExpenses.map((expense) {
      final values = [
        expense.date.toIso8601String(),
        expense.category,
        expense.title,
        expense.amount.toStringAsFixed(2),
        expense.isRecurring ? 'yes' : 'no',
      ];
      return values
          .map((value) => '"${value.replaceAll('"', '""')}"')
          .join(',');
    }).toList();

    final csv = [header, ...rows].join('\n');
    final file = XFile.fromData(
      const Utf8Encoder().convert(csv),
      mimeType: 'text/csv',
      name: 'expenses.csv',
    );

    await SharePlus.instance.share(
      ShareParams(
        text: csv,
        files: [file],
      ),
    );
  }
}