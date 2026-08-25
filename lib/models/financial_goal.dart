import 'package:hive/hive.dart';

part 'financial_goal.g.dart';

@HiveType(typeId: 1)
class FinancialGoal extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final double targetAmount;

  @HiveField(3)
  final double savedAmount;

  @HiveField(4)
  final DateTime? targetDate;

  FinancialGoal({
    required this.id,
    required this.title,
    required this.targetAmount,
    this.savedAmount = 0,
    this.targetDate,
  });

  double get progress => targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0.0, 1.0);
}