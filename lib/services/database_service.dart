import 'package:hive/hive.dart';
import '../models/expense.dart';
import '../models/financial_goal.dart';

class DatabaseService {
  static const String _boxName = 'expenses';
  static const String goalsBoxName = 'financial_goals';
  late Box<Expense> _box;
  late Box<FinancialGoal> _goals;

  Future<void> init() async {
    _box = await Hive.openBox<Expense>(_boxName);
    _goals = await Hive.openBox<FinancialGoal>(goalsBoxName);
  }

  Future<void> addExpense(Expense expense) => _box.put(expense.id, expense);

  Future<void> deleteExpense(String id) => _box.delete(id);

  Future<void> saveGoal(FinancialGoal goal) => _goals.put(goal.id, goal);

  Future<void> deleteGoal(String id) => _goals.delete(id);

  List<FinancialGoal> getAllGoals() => _goals.values.toList();

  List<Expense> getAllExpenses() => _box.values.toList();

  double getTotalSpent() => getAllExpenses().fold(0, (sum, e) => sum + e.amount);

  Map<String, double> getCategoryTotals() {
    final expenses = getAllExpenses();
    final totals = <String, double>{};
    for (var e in expenses) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    return totals;
  }
}