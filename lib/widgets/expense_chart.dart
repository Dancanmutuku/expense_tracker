import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class ExpenseChart extends StatelessWidget {
  final Map<String, double> data;

  const ExpenseChart({super.key, required this.data});

  final List<Color> _colors = const [
    Colors.teal, Colors.orange, Colors.purple, 
    Colors.green, Colors.red, Colors.blue, Colors.indigo
  ];

  @override
  Widget build(BuildContext context) {
    final entries = data.entries.toList();
    final total = data.values.fold(0.0, (a, b) => a + b);

    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 40,
        sections: List.generate(entries.length, (i) {
          final percent = (entries[i].value / total) * 100;
          return PieChartSectionData(
            color: _colors[i % _colors.length],
            value: entries[i].value,
            title: '${percent.toStringAsFixed(0)}%',
            radius: 60,
            titleStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          );
        }),
      ),
    );
  }
}