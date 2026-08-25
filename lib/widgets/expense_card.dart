import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/expense.dart';

class ExpenseCard extends StatelessWidget {
  final Expense expense;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const ExpenseCard({super.key, required this.expense, required this.onDelete, required this.onEdit});

  final Map<String, IconData> _categoryIcons = const {
    'Food': Icons.restaurant,
    'Transport': Icons.directions_car,
    'Bills': Icons.receipt,
    'Entertainment': Icons.movie,
    'Shopping': Icons.shopping_bag,
    'Health': Icons.health_and_safety,
    'Other': Icons.category,
  };

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(expense.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: ListTile(
          onTap: onEdit,
          leading: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(
              _categoryIcons[expense.category] ?? Icons.category,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          title: Text(expense.title),
          subtitle: Text(
            '${expense.isIncome ? 'Income' : expense.category} • ${DateFormat.MMMd().format(expense.date)}'
            '${expense.isRecurring ? ' • Recurring' : ''} • ${expense.paymentMethod}'
            '${expense.splitTotal > 1 ? ' • Split ${expense.splitTotal} ways' : ''}',
          ),
          trailing: Text(
            '${expense.isIncome ? '+' : '-'}${expense.currency} ${expense.personalAmount.toStringAsFixed(2)}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }
}