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

  List<Expense> get expenses => _expenses;
  bool get isLoading => _isLoading;
  String get selectedMonth => _selectedMonth;
  Map<String, double> get categoryBudgets => Map.unmodifiable(_categoryBudgets);

  Future<void> loadExpenses() async {
    _isLoading = true;
    notifyListeners();
    await _db.init();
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
    final recurring = _expenses.where((expense) => expense.isRecurring).toList();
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

  double get totalSpent => _db.getTotalSpent();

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
    return expensesForMonth(monthKey).fold(0.0, (sum, expense) => sum + expense.amount);
  }

  Map<String, double> get categoryTotals => _db.getCategoryTotals();

  Map<String, double> categoryTotalsForMonth(String monthKey) {
    final totals = <String, double>{};
    for (final expense in expensesForMonth(monthKey)) {
      totals[expense.category] = (totals[expense.category] ?? 0) + expense.amount;
    }
    return totals;
  }

  double totalSpentByCategory(String category, [String? monthKey]) {
    final expenses = monthKey == null ? _expenses : expensesForMonth(monthKey);
    return expenses
        .where((expense) => expense.category == category)
        .fold(0.0, (sum, expense) => sum + expense.amount);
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

  double getCategoryBudget(String category) => _categoryBudgets[category] ?? 0;

  List<MapEntry<String, double>> get categoryBudgetEntries {
    final entries = _categoryBudgets.entries.toList();
    entries.sort((a, b) => a.key.compareTo(b.key));
    return entries;
  }

  Future<void> _loadBudgets() async {
    final prefs = await SharedPreferences.getInstance();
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
  }

  static String _monthKey(DateTime date) => '${date.year}-${date.month.toString().padLeft(2, '0')}';
}