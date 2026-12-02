import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/l10n.dart';
import '../../core/models/doctor_insights.dart';
import '../../theme.dart';

/// Completed vs missed sessions over the last seven days.
class WeeklyCompletionChart extends StatelessWidget {
  const WeeklyCompletionChart({super.key, required this.days});

  final List<DailyCompletion> days;

  @override
  Widget build(BuildContext context) {
    final maxTotal = days.fold<int>(
        0, (value, day) => math.max(value, day.total));
    final maxY = math.max(2, maxTotal + 1).toDouble();

    return kCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                context.tr('Session completion', 'إتمام الجلسات'),
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800, color: K.navy),
              ),
              const SizedBox(height: 2),
              Text(
                context.tr('Last 7 days', 'آخر 7 أيام'),
                style: const TextStyle(fontSize: 11.5, color: K.muted),
              ),
            ]),
          ),
          _Legend(color: K.green, label: context.tr('Completed', 'مكتملة')),
          const SizedBox(width: 10),
          _Legend(color: K.red.withValues(alpha: 0.55), label: context.tr('Missed', 'فائتة')),
        ]),
        const SizedBox(height: 18),
        SizedBox(
          height: 168,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              alignment: BarChartAlignment.spaceAround,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              barTouchData: BarTouchData(enabled: false),
              titlesData: FlTitlesData(
                leftTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= days.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          weekdayShort(days[index].date,
                              ar: context.isArabic),
                          style:
                              const TextStyle(fontSize: 10, color: K.muted),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < days.length; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 3,
                    barRods: [
                      BarChartRodData(
                        toY: days[i].completed.toDouble(),
                        width: 9,
                        color: K.green,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      BarChartRodData(
                        toY: days[i].missed.toDouble(),
                        width: 9,
                        color: K.red.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(fontSize: 11, color: K.muted)),
    ]);
  }
}
