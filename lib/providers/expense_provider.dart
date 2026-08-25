import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/expense.dart';
import '../services/database_service.dart';

class ExpenseProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final Map<String, double> _categoryBudgets = {};
  List<Expense> _expenses = [];
  bool _isLoading = false;
  String _selectedMonth = 'all';
  double _monthlyBudget = 0;

  List<Expense> get expenses => _expenses;
  bool get isLoading => _isLoading;
  String get selectedMonth => _selectedMonth;
  Map<String, double> get categoryBudgets => Map.unmodifiable(_categoryBudgets);
  double get monthlyBudget => _monthlyBudget;

  Future<void> loadExpenses() async {
    _isLoading = true;
    notifyListeners();
    await _db.init();
    if (_db.getAllExpenses().isEmpty) {
      await _seedData();
    }
    _expenses = _db.getAllExpenses()
      ..sort((a, b) => b.date.compareTo(a.date));
    await _loadBudgets();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addExpense(Expense expense) async {
    await _db.addExpense(expense);
    await loadExpenses();
  }

  void addLocalExpense(Expense expense) {
    _expenses.add(expense);
    _expenses.sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
  }

  Future<void> deleteExpense(String id) async {
    await _db.deleteExpense(id);
    await loadExpenses();
  }

  Future<void> syncRecurringExpenses() async {
    final recurring = _expenses.where((expense) => expense.isRecurring && !expense.isIncome).toList();
    for (final expense in recurring) {
      final nextMonth = DateTime(expense.date.year, expense.date.month + 1, expense.date.day);
      final exists = _expenses.any((item) =>
          item.title == expense.title &&
          item.category == expense.category &&
          item.date.year == nextMonth.year &&
          item.date.month == nextMonth.month);

      if (!exists) {
        await _db.addExpense(Expense(
          id: '${expense.id}-next',
          title: expense.title,
          amount: expense.amount,
          date: nextMonth,
          category: expense.category,
          isRecurring: true,
        ));
      }
    }
    await loadExpenses();
  }

    double get totalSpent => _expenses
      .where((expense) => !expense.isIncome)
      .fold(0.0, (sum, expense) => sum + expense.personalAmount);

    double get totalIncome => _expenses
      .where((expense) => expense.isIncome)
      .fold(0.0, (sum, expense) => sum + expense.amount);

    double get netSavings => totalIncome - totalSpent;

  List<String> get monthOptions {
    final months = _expenses
        .map((expense) => _monthKey(expense.date))
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));
    return ['all', ...months];
  }

  List<Expense> get visibleExpenses => expensesForMonth(_selectedMonth);

  List<Expense> expensesForMonth(String monthKey) {
    if (monthKey == 'all') {
      return List<Expense>.from(_expenses);
    }

    final parts = monthKey.split('-');
    if (parts.length != 2) {
      return const [];
    }

    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null) {
      return const [];
    }

    return _expenses.where((expense) {
      return expense.date.year == year && expense.date.month == month;
    }).toList();
  }

  double totalSpentForMonth(String monthKey) {
    return expensesForMonth(monthKey)
        .where((expense) => !expense.isIncome)
        .fold(0.0, (sum, expense) => sum + expense.personalAmount);
  }

  List<double> get spendingTrend {
    final now = DateTime.now();
    return List.generate(6, (index) {
      final date = DateTime(now.year, now.month - (5 - index), 1);
      return totalSpentForMonth(_monthKey(date));
    });
  }

  Map<String, double> get categoryTotals => categoryTotalsForMonth('all');

  Map<String, double> categoryTotalsForMonth(String monthKey) {
    final totals = <String, double>{};
    for (final expense in expensesForMonth(monthKey)) {
      if (!expense.isIncome) {
        totals[expense.category] = (totals[expense.category] ?? 0) + expense.personalAmount;
      }
    }
    return totals;
  }

  double totalSpentByCategory(String category, [String? monthKey]) {
    final expenses = monthKey == null ? _expenses : expensesForMonth(monthKey);
    return expenses
      .where((expense) => expense.category == category && !expense.isIncome)
      .fold(0.0, (sum, expense) => sum + expense.personalAmount);
  }

  void setSelectedMonth(String monthKey) {
    _selectedMonth = monthKey;
    notifyListeners();
  }

  void setCategoryBudget(String category, double amount) {
    _categoryBudgets[category] = amount;
    _saveBudgets();
    notifyListeners();
  }

  void setMonthlyBudget(double amount) {
    _monthlyBudget = amount;
    _saveBudgets();
    notifyListeners();
  }

  double getCategoryBudget(String category) => _categoryBudgets[category] ?? 0;

  List<MapEntry<String, double>> get categoryBudgetEntries {
    final entries = _categoryBudgets.entries.toList();
    entries.sort((a, b) => a.key.compareTo(b.key));
    return entries;
  }

  Future<void> _loadBudgets() async {
    final prefs = await SharedPreferences.getInstance();
    _monthlyBudget = prefs.getDouble('monthly_budget') ?? 0;
    final stored = prefs.getStringList('category_budgets') ?? [];
    _categoryBudgets.clear();
    for (final item in stored) {
      final parts = item.split('|');
      if (parts.length == 2) {
        final category = parts[0];
        final amount = double.tryParse(parts[1]);
        if (amount != null) {
          _categoryBudgets[category] = amount;
        }
      }
    }
  }

  Future<void> _saveBudgets() async {
    final prefs = await SharedPreferences.getInstance();
    final values = _categoryBudgets.entries
        .map((entry) => '${entry.key}|${entry.value.toStringAsFixed(2)}')
        .toList();
    await prefs.setStringList('category_budgets', values);
    await prefs.setDouble('monthly_budget', _monthlyBudget);
  }

  Future<void> _seedData() async {
    final now = DateTime.now();
    final seed = [
      Expense(id: 'seed-salary', title: 'Monthly salary', amount: 4200, date: DateTime(now.year, now.month, 1), category: 'Salary', currency: 'USD', isIncome: true),
      Expense(id: 'seed-rent', title: 'Apartment rent', amount: 1450, date: DateTime(now.year, now.month, 2), category: 'Bills', currency: 'USD', isRecurring: true),
      Expense(id: 'seed-groceries', title: 'Market groceries', amount: 186.40, date: DateTime(now.year, now.month, 5), category: 'Food', currency: 'USD'),
      Expense(id: 'seed-dinner', title: 'Group dinner', amount: 120, date: DateTime(now.year, now.month, 9), category: 'Food', currency: 'USD', splitWith: 'Alex, Priya', splitTotal: 3),
      Expense(id: 'seed-subscription', title: 'Streaming bundle', amount: 24.99, date: DateTime(now.year, now.month, 12), category: 'Entertainment', currency: 'USD', isRecurring: true),
      Expense(id: 'seed-train', title: 'Train pass', amount: 75, date: DateTime(now.year, now.month, 16), category: 'Transport', currency: 'EUR'),
      Expense(id: 'seed-trip', title: 'Weekend hotel', amount: 310, date: DateTime(now.year, now.month, 19), category: 'Travel', currency: 'GBP', splitWith: 'Sam', splitTotal: 2),
    ];
    for (final expense in seed) {
      await _db.addExpense(expense);
    }
    _categoryBudgets.addAll({'Food': 450, 'Bills': 1600, 'Transport': 250, 'Entertainment': 120});
    _monthlyBudget = 2600;
    await _saveBudgets();
  }

  static String _monthKey(DateTime date) => '${date.year}-${date.month.toString().padLeft(2, '0')}';
}