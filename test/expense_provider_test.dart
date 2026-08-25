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

    test('calculates income and personal share for split expenses', () {
      final provider = ExpenseProvider();
      provider.addLocalExpense(Expense(
        id: 'income',
        title: 'Salary',
        amount: 1000,
        date: DateTime(2026, 8, 1),
        category: 'Salary',
        isIncome: true,
      ));
      provider.addLocalExpense(Expense(
        id: 'shared',
        title: 'Dinner',
        amount: 90,
        date: DateTime(2026, 8, 2),
        category: 'Food',
        splitTotal: 3,
      ));

      expect(provider.totalIncome, 1000);
      expect(provider.totalSpent, 30);
      expect(provider.netSavings, 970);
    });

    test('filters transactions by search text and payment method', () {
      final provider = ExpenseProvider();
      provider.addLocalExpense(Expense(id: 'cash', title: 'Market groceries', amount: 20, date: DateTime(2026, 8, 2), category: 'Food', paymentMethod: 'Cash'));
      provider.addLocalExpense(Expense(id: 'card', title: 'Cinema', amount: 15, date: DateTime(2026, 8, 3), category: 'Entertainment', paymentMethod: 'Card'));

      provider.setSearchQuery('market');
      expect(provider.filteredExpenses.map((expense) => expense.id), ['cash']);
      provider.setSearchQuery('');
      provider.setPaymentMethodFilter('Card');
      expect(provider.filteredExpenses.map((expense) => expense.id), ['card']);
    });
  });
}
