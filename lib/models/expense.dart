import 'package:hive/hive.dart';

part 'expense.g.dart';

@HiveType(typeId: 0)
class Expense extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final double amount;

  @HiveField(3)
  final DateTime date;

  @HiveField(4)
  final String category;

  @HiveField(5)
  final bool isRecurring;

  @HiveField(6)
  final bool isIncome;

  @HiveField(7)
  final String currency;

  @HiveField(8)
  final String? splitWith;

  @HiveField(9)
  final int splitTotal;

  @HiveField(10)
  final String paymentMethod;

  Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    this.isRecurring = false,
    this.isIncome = false,
    this.currency = 'USD',
    this.splitWith,
    this.splitTotal = 1,
    this.paymentMethod = 'Card',
  });

  double get personalAmount => splitTotal > 1 ? amount / splitTotal : amount;
}