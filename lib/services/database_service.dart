import 'package:hive/hive.dart';
import '../models/expense.dart';

class DatabaseService {
  static const String _boxName = 'expenses';
  late Box<Expense> _box;

  Future<void> init() async {
    _box = await Hive.openBox<Expense>(_boxName);
  }

  Future<void> addExpense(Expense expense) => _box.put(expense.id, expense);

  Future<void> deleteExpense(String id) => _box.delete(id);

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