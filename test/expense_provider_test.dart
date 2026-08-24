import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ExpenseProvider filtering', () {
    test('returns expenses for the selected month', () {
      final provider = ExpenseProvider();

      provider.addLocalExpense(
        Expense(
          id: '1',
          title: 'Groceries',
          amount: 25,
          date: DateTime(2026, 8, 10),
          category: 'Food',
        ),
      );

      provider.addLocalExpense(
        Expense(
          id: '2',
          title: 'Train ticket',
          amount: 15,
          date: DateTime(2026, 9, 5),
          category: 'Transport',
        ),
      );

      expect(provider.expensesForMonth('2026-08').length, 1);
      expect(provider.expensesForMonth('2026-09').length, 1);
      expect(provider.expensesForMonth('all').length, 2);
    });
  });
}
