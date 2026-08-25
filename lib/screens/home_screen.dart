import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/expense_provider.dart';
import '../widgets/expense_card.dart';
import '../widgets/expense_chart.dart';
import '../widgets/spending_trend_chart.dart';
import 'add_expense_screen.dart';
import 'goals_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final currency = NumberFormat.currency(symbol: '\$');
    final filteredExpenses = provider.filteredExpenses;
    final chartData = provider.categoryTotalsForMonth(provider.selectedMonth);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Expenses'),
        centerTitle: true,
        actions: [
          IconButton(icon: const Icon(Icons.flag_outlined), tooltip: 'Financial goals', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalsScreen()))),
          IconButton(icon: const Icon(Icons.settings_outlined), tooltip: 'Settings', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
          PopupMenuButton<String>(
            icon: const Icon(Icons.ios_share_rounded),
            tooltip: 'Export data',
            onSelected: (format) {
              if (format == 'csv') _exportCsv(context, provider);
              if (format == 'pdf') _exportPdf(provider);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'csv', child: Text('Export CSV')),
              PopupMenuItem(value: 'pdf', child: Text('Export PDF')),
            ],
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
                        const SizedBox(height: 12),
                        TextField(
                          decoration: InputDecoration(
                            labelText: 'Search transactions',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: provider.searchQuery.isEmpty ? null : IconButton(icon: const Icon(Icons.clear), onPressed: provider.clearFilters),
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: provider.setSearchQuery,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: DropdownButtonFormField<String>(
                              initialValue: provider.categoryFilter,
                              decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                              items: ['All categories', ...provider.expenses.map((expense) => expense.category).toSet()]
                                  .map((value) => DropdownMenuItem(value: value, child: Text(value, overflow: TextOverflow.ellipsis))).toList(),
                              onChanged: (value) { if (value != null) provider.setCategoryFilter(value); },
                            )),
                            const SizedBox(width: 8),
                            Expanded(child: DropdownButtonFormField<String>(
                              initialValue: provider.paymentMethodFilter,
                              decoration: const InputDecoration(labelText: 'Payment', border: OutlineInputBorder()),
                              items: ['All methods', ...provider.expenses.map((expense) => expense.paymentMethod).toSet()]
                                  .map((value) => DropdownMenuItem(value: value, child: Text(value, overflow: TextOverflow.ellipsis))).toList(),
                              onChanged: (value) { if (value != null) provider.setPaymentMethodFilter(value); },
                            )),
                          ],
                        ),
                        Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                          onPressed: () => _pickDateRange(context, provider),
                          icon: const Icon(Icons.date_range),
                          label: Text(provider.fromDate == null ? 'Filter by date' : '${DateFormat.MMMd().format(provider.fromDate!)} - ${DateFormat.MMMd().format(provider.toDate!)}'),
                        )),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(child: _Metric(label: 'Spent', value: currency.format(provider.totalSpentForMonth(provider.selectedMonth)))),
                            Expanded(child: _Metric(label: 'Income', value: currency.format(provider.totalIncomeForMonth(provider.selectedMonth)), color: Colors.green)),
                            Expanded(child: _Metric(label: 'Net', value: currency.format(provider.netSavingsForMonth(provider.selectedMonth)), color: provider.netSavingsForMonth(provider.selectedMonth) >= 0 ? Colors.green : Colors.red)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('Savings rate: ${provider.savingsRateForMonth(provider.selectedMonth).toStringAsFixed(0)}%', style: Theme.of(context).textTheme.labelLarge),
                        const SizedBox(height: 20),
                        Text('Spending trend', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        SizedBox(height: 150, child: SpendingTrendChart(values: provider.spendingTrend)),
                        const SizedBox(height: 16),
                        if (provider.monthlyBudget > 0) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Monthly budget', style: Theme.of(context).textTheme.titleMedium),
                              Text('${currency.format(provider.totalSpentForMonth(provider.selectedMonth))} / ${currency.format(provider.monthlyBudget)}'),
                            ],
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            value: (provider.totalSpentForMonth(provider.selectedMonth) / provider.monthlyBudget).clamp(0.0, 1.0),
                            minHeight: 9,
                            color: provider.totalSpentForMonth(provider.selectedMonth) >= provider.monthlyBudget * .8 ? Colors.orange : null,
                          ),
                          if (provider.totalSpentForMonth(provider.selectedMonth) >= provider.monthlyBudget * .8)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                provider.totalSpentForMonth(provider.selectedMonth) >= provider.monthlyBudget ? 'Monthly budget exceeded' : 'You are close to your monthly limit',
                                style: TextStyle(color: Colors.orange.shade800, fontWeight: FontWeight.w600),
                              ),
                            ),
                          TextButton.icon(
                            onPressed: () => _showMonthlyBudgetDialog(context, provider),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Adjust monthly budget'),
                          ),
                          const SizedBox(height: 12),
                        ],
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
                                  color: spent >= limit * .8 ? Colors.orange : null,
                                ),
                                if (spent >= limit * .8)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(spent >= limit ? 'Over category limit' : 'Close to category limit', style: TextStyle(color: Colors.orange.shade800, fontSize: 12)),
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
                    child: Center(child: Text('No transactions match your filters.')),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => ExpenseCard(
                        expense: filteredExpenses[index],
                        onDelete: () => provider.deleteExpense(filteredExpenses[index].id),
                        onEdit: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddExpenseScreen(expense: filteredExpenses[index]))),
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

  static Future<void> _pickDateRange(BuildContext context, ExpenseProvider provider) async {
    final range = await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime.now(), initialDateRange: provider.fromDate == null || provider.toDate == null ? null : DateTimeRange(start: provider.fromDate!, end: provider.toDate!));
    if (range != null) provider.setDateRange(range.start, range.end);
  }

  static Widget _Metric({required String label, required String value, Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 3),
        Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: color)),
      ],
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
    final categories = ['Food', 'Transport', 'Bills', 'Entertainment', 'Shopping', 'Health', 'Travel', 'Other'];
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

  static void _showMonthlyBudgetDialog(BuildContext context, ExpenseProvider provider) {
    final controller = TextEditingController(text: provider.monthlyBudget.toStringAsFixed(2));
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Monthly budget'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Limit', prefixText: '\$ '),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(controller.text);
              if (value != null && value >= 0) provider.setMonthlyBudget(value);
              Navigator.pop(dialogContext);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  static Future<void> _exportCsv(BuildContext context, ExpenseProvider provider) async {
    final header = 'date,type,category,title,amount,currency,personal_share,recurring,split_with';
    final rows = provider.visibleExpenses.map((expense) {
      final values = [
        expense.date.toIso8601String(),
        expense.isIncome ? 'income' : 'expense',
        expense.category,
        expense.title,
        expense.amount.toStringAsFixed(2),
        expense.currency,
        expense.personalAmount.toStringAsFixed(2),
        expense.isRecurring ? 'yes' : 'no',
        expense.splitWith ?? '',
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

  static Future<void> _exportPdf(ExpenseProvider provider) async {
    final lines = [
      'Expense Tracker Report',
      'Generated ${DateFormat.yMMMd().format(DateTime.now())}',
      '',
      ...provider.visibleExpenses.map((expense) =>
          '${DateFormat.yMd().format(expense.date)} | ${expense.title} | ${expense.currency} ${expense.personalAmount.toStringAsFixed(2)}'),
    ];
    final content = lines.map((line) => line.replaceAll('(', '\\(').replaceAll(')', '\\)')).join(') Tj 0 -16 Td (');
    final stream = 'BT /F1 11 Tf 40 780 Td ($content) Tj ET';
    final pdf = '%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 612 792]/Resources<</Font<</F1 4 0 R>>>>/Contents 5 0 R>>endobj\n4 0 obj<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>endobj\n5 0 obj<</Length ${stream.length}>>stream\n$stream\nendstream endobj\ntrailer<</Root 1 0 R>>\n%%EOF';
    await SharePlus.instance.share(
      ShareParams(files: [XFile.fromData(Utf8Encoder().convert(pdf), mimeType: 'application/pdf', name: 'expense-report.pdf')]),
    );
  }
}