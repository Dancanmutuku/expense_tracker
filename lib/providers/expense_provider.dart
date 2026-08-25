import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/expense.dart';
import '../models/financial_goal.dart';
import '../services/database_service.dart';

class ExpenseProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final Map<String, double> _categoryBudgets = {};
  List<Expense> _expenses = [];
  bool _isLoading = false;
  String _selectedMonth = 'all';
  double _monthlyBudget = 0;
  String _searchQuery = '';
  String _categoryFilter = 'All categories';
  String _paymentMethodFilter = 'All methods';
  DateTime? _fromDate;
  DateTime? _toDate;
  List<FinancialGoal> _goals = [];

  List<Expense> get expenses => _expenses;
  bool get isLoading => _isLoading;
  String get selectedMonth => _selectedMonth;
  Map<String, double> get categoryBudgets => Map.unmodifiable(_categoryBudgets);
  double get monthlyBudget => _monthlyBudget;
  String get searchQuery => _searchQuery;
  String get categoryFilter => _categoryFilter;
  String get paymentMethodFilter => _paymentMethodFilter;
  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;
  List<FinancialGoal> get goals => List.unmodifiable(_goals);

  Future<void> loadExpenses() async {
    _isLoading = true;
    notifyListeners();
    await _db.init();
    if (_db.getAllExpenses().isEmpty) {
      await _seedData();
    }
    _expenses = _db.getAllExpenses()
      ..sort((a, b) => b.date.compareTo(a.date));
    _goals = _db.getAllGoals();
    final currentMonth = _monthKey(DateTime.now());
    _selectedMonth = _expenses.any((expense) => _monthKey(expense.date) == currentMonth) ? currentMonth : 'all';
    await _loadBudgets();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addExpense(Expense expense) async {
    await _db.addExpense(expense);
    await loadExpenses();
  }

  Future<void> updateExpense(Expense expense) async {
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
          isIncome: expense.isIncome,
          currency: expense.currency,
          splitWith: expense.splitWith,
          splitTotal: expense.splitTotal,
          paymentMethod: expense.paymentMethod,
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

    double totalIncomeForMonth(String monthKey) => expensesForMonth(monthKey)
        .where((expense) => expense.isIncome)
        .fold(0.0, (sum, expense) => sum + expense.amount);

    double netSavingsForMonth(String monthKey) => totalIncomeForMonth(monthKey) - totalSpentForMonth(monthKey);

    double savingsRateForMonth(String monthKey) {
      final income = totalIncomeForMonth(monthKey);
      return income <= 0 ? 0 : (netSavingsForMonth(monthKey) / income) * 100;
    }

  List<String> get monthOptions {
    final months = _expenses
        .map((expense) => _monthKey(expense.date))
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));
    return ['all', ...months];
  }

  List<Expense> get visibleExpenses => expensesForMonth(_selectedMonth);

  List<Expense> get filteredExpenses {
    final query = _searchQuery.trim().toLowerCase();
    return visibleExpenses.where((expense) {
      final matchesText = query.isEmpty || expense.title.toLowerCase().contains(query) || expense.category.toLowerCase().contains(query) || expense.paymentMethod.toLowerCase().contains(query);
      final matchesCategory = _categoryFilter == 'All categories' || expense.category == _categoryFilter;
      final matchesMethod = _paymentMethodFilter == 'All methods' || expense.paymentMethod == _paymentMethodFilter;
      final matchesFrom = _fromDate == null || !expense.date.isBefore(_fromDate!);
      final matchesTo = _toDate == null || !expense.date.isAfter(_toDate!);
      return matchesText && matchesCategory && matchesMethod && matchesFrom && matchesTo;
    }).toList();
  }

  void setSearchQuery(String value) { _searchQuery = value; notifyListeners(); }

  void setCategoryFilter(String value) { _categoryFilter = value; notifyListeners(); }

  void setPaymentMethodFilter(String value) { _paymentMethodFilter = value; notifyListeners(); }

  void setDateRange(DateTime? from, DateTime? to) { _fromDate = from; _toDate = to; notifyListeners(); }

  void clearFilters() {
    _searchQuery = '';
    _categoryFilter = 'All categories';
    _paymentMethodFilter = 'All methods';
    _fromDate = null;
    _toDate = null;
    notifyListeners();
  }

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
      Expense(id: 'seed-salary', title: 'Monthly salary', amount: 4200, date: DateTime(now.year, now.month, 1), category: 'Salary', currency: 'USD', paymentMethod: 'Bank', isIncome: true),
      Expense(id: 'seed-rent', title: 'Apartment rent', amount: 1450, date: DateTime(now.year, now.month, 2), category: 'Bills', currency: 'USD', paymentMethod: 'Bank', isRecurring: true),
      Expense(id: 'seed-groceries', title: 'Market groceries', amount: 186.40, date: DateTime(now.year, now.month, 5), category: 'Food', currency: 'USD', paymentMethod: 'Card'),
      Expense(id: 'seed-dinner', title: 'Group dinner', amount: 120, date: DateTime(now.year, now.month, 9), category: 'Food', currency: 'USD', paymentMethod: 'M-Pesa', splitWith: 'Alex, Priya', splitTotal: 3),
      Expense(id: 'seed-subscription', title: 'Streaming bundle', amount: 24.99, date: DateTime(now.year, now.month, 12), category: 'Entertainment', currency: 'USD', paymentMethod: 'PayPal', isRecurring: true),
      Expense(id: 'seed-train', title: 'Train pass', amount: 75, date: DateTime(now.year, now.month, 16), category: 'Transport', currency: 'EUR', paymentMethod: 'Cash'),
      Expense(id: 'seed-trip', title: 'Weekend hotel', amount: 310, date: DateTime(now.year, now.month, 19), category: 'Travel', currency: 'GBP', paymentMethod: 'Card', splitWith: 'Sam', splitTotal: 2),
    ];
    for (final expense in seed) {
      await _db.addExpense(expense);
    }
    _categoryBudgets.addAll({'Food': 450, 'Bills': 1600, 'Transport': 250, 'Entertainment': 120});
    _monthlyBudget = 2600;
    await _saveBudgets();
    await _db.saveGoal(FinancialGoal(id: 'seed-laptop', title: 'New laptop', targetAmount: 50000, savedAmount: 18500));
  }

  Future<void> saveGoal(FinancialGoal goal) async { await _db.saveGoal(goal); _goals = _db.getAllGoals(); notifyListeners(); }

  Future<void> deleteGoal(String id) async { await _db.deleteGoal(id); _goals = _db.getAllGoals(); notifyListeners(); }

  String createBackup() => jsonEncode({
    'expenses': _expenses.map((expense) => {'id': expense.id, 'title': expense.title, 'amount': expense.amount, 'date': expense.date.toIso8601String(), 'category': expense.category, 'isRecurring': expense.isRecurring, 'isIncome': expense.isIncome, 'currency': expense.currency, 'splitWith': expense.splitWith, 'splitTotal': expense.splitTotal, 'paymentMethod': expense.paymentMethod}).toList(),
    'goals': _goals.map((goal) => {'id': goal.id, 'title': goal.title, 'targetAmount': goal.targetAmount, 'savedAmount': goal.savedAmount, 'targetDate': goal.targetDate?.toIso8601String()}).toList(),
  });

  Future<void> restoreBackup(String raw) async {
    final backup = jsonDecode(raw) as Map<String, dynamic>;
    for (final item in (backup['expenses'] as List<dynamic>? ?? [])) {
      final data = item as Map<String, dynamic>;
      await _db.addExpense(Expense(id: data['id'] as String, title: data['title'] as String, amount: (data['amount'] as num).toDouble(), date: DateTime.parse(data['date'] as String), category: data['category'] as String, isRecurring: data['isRecurring'] as bool? ?? false, isIncome: data['isIncome'] as bool? ?? false, currency: data['currency'] as String? ?? 'USD', splitWith: data['splitWith'] as String?, splitTotal: data['splitTotal'] as int? ?? 1, paymentMethod: data['paymentMethod'] as String? ?? 'Card'));
    }
    for (final item in (backup['goals'] as List<dynamic>? ?? [])) {
      final data = item as Map<String, dynamic>;
      await _db.saveGoal(FinancialGoal(id: data['id'] as String, title: data['title'] as String, targetAmount: (data['targetAmount'] as num).toDouble(), savedAmount: (data['savedAmount'] as num? ?? 0).toDouble(), targetDate: data['targetDate'] == null ? null : DateTime.parse(data['targetDate'] as String)));
    }
    await loadExpenses();
  }

  static String _monthKey(DateTime date) => '${date.year}-${date.month.toString().padLeft(2, '0')}';
}