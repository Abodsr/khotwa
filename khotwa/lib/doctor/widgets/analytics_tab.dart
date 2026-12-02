import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/khotwa_store.dart';
import '../../core/l10n.dart';
import '../../core/models/doctor_insights.dart';
import '../../core/models/session_log.dart';
import '../../shared/widgets/empty_state.dart';
import '../../theme.dart';

/// Tab 3 of the patient profile — progress analytics.
///
/// Two charts the brief asks for: how form accuracy trends week by week, and
/// how attendance (completed against missed sessions) moves over the same
/// weeks. Both come from the same session logs the history tab lists.
class AnalyticsTab extends StatelessWidget {
  const AnalyticsTab({super.key, required this.patientId});

  final String patientId;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final weeks = store.weeklyProgressFor(patientId, weeks: 6);
    final counts = store.sessionStatusCounts(patientId);
    final horizontal = MediaQuery.sizeOf(context).width >= 900 ? 24.0 : 16.0;
    final hasAnyData = weeks.any((w) => w.hasData);

    return ListView(
      padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('Progress analytics', 'تحليلات التقدم'),
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800, color: K.navy),
              ),
            ),
            statusChip(
              context.tr('Last 6 weeks', 'آخر 6 أسابيع'),
              K.muted,
              icon: Icons.calendar_view_week_rounded,
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, constraints) {
          final twoColumns = constraints.maxWidth >= 720;
          final tiles = [
            _MetricTile(
              label: context.tr('Form accuracy (7d)', 'دقة الأداء (7 أيام)'),
              value: percentLabel(store.accuracyFor(patientId)),
              caption: context.tr('Average of completed sessions',
                  'متوسط الجلسات المكتملة'),
              icon: Icons.track_changes_rounded,
              color: K.blue,
            ),
            _MetricTile(
              label: context.tr('Attendance (28d)', 'الحضور (28 يوم)'),
              value: percentLabel(store.adherenceFor(patientId)),
              caption: context.tr('Sessions attended on schedule',
                  'الجلسات اللي حضرها في ميعادها'),
              icon: Icons.event_available_rounded,
              color: K.green,
            ),
            _MetricTile(
              label: context.tr('Sessions completed', 'جلسات مكتملة'),
              value: '${counts[SessionStatus.completed] ?? 0}',
              caption: context.tr(
                '${counts[SessionStatus.missed] ?? 0} missed • ${counts[SessionStatus.interrupted] ?? 0} interrupted',
                '${counts[SessionStatus.missed] ?? 0} فائتة • ${counts[SessionStatus.interrupted] ?? 0} متوقفة',
              ),
              icon: Icons.check_circle_outline_rounded,
              color: K.navy,
            ),
            _MetricTile(
              label: context.tr('Correct reps', 'تكرارات صحيحة'),
              value: '${store.totalCorrectRepsFor(patientId)}',
              caption: context.tr(
                '${store.totalIncorrectRepsFor(patientId)} incorrect total',
                '${store.totalIncorrectRepsFor(patientId)} غلط إجمالًا',
              ),
              icon: Icons.repeat_rounded,
              color: K.amber,
            ),
          ];

          if (!twoColumns) {
            return Column(children: [
              for (var i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                Row(children: [Expanded(child: tiles[i])]),
              ],
            ]);
          }
          return Column(children: [
            Row(children: [
              Expanded(child: tiles[0]),
              const SizedBox(width: 8),
              Expanded(child: tiles[1]),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: tiles[2]),
              const SizedBox(width: 8),
              Expanded(child: tiles[3]),
            ]),
          ]);
        }),
        const SizedBox(height: 14),
        if (!hasAnyData)
          EmptyState(
            icon: Icons.insights_outlined,
            title: context.tr('No analytics yet', 'مفيش تحليلات بعد'),
            message: context.tr(
              'Charts fill in after the first few sessions.',
              'الرسومات بتتملى بعد أول كام جلسة.',
            ),
          )
        else ...[
          _AccuracyTrendCard(weeks: weeks),
          const SizedBox(height: 12),
          _AttendanceCard(weeks: weeks),
        ],
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: K.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: K.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w800, color: K.navy),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, color: K.muted),
          ),
        ],
      ),
    );
  }
}

class _AccuracyTrendCard extends StatelessWidget {
  const _AccuracyTrendCard({required this.weeks});

  final List<WeeklyProgress> weeks;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final withData = <int>[
      for (var i = 0; i < weeks.length; i++)
        if (weeks[i].hasData) i,
    ];
    final first = weeks[withData.first];
    final last = weeks[withData.last];
    final delta = (last.accuracy - first.accuracy) * 100;

    return kCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Form accuracy trend', 'تطور دقة الأداء'),
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: K.navy),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr(
                        'Share of correct reps per week',
                        'نسبة التكرارات الصح كل أسبوع',
                      ),
                      style:
                          const TextStyle(fontSize: 11.5, color: K.muted),
                    ),
                  ],
                ),
              ),
              if (withData.length > 1)
                statusChip(
                  '${delta >= 0 ? '+' : ''}${delta.round()}%',
                  delta >= 0 ? K.green : K.red,
                  icon: delta >= 0
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 176,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (weeks.length - 1).toDouble(),
                minY: 0,
                maxY: 100,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: K.navy.withValues(alpha: 0.06),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineTouchData: const LineTouchData(enabled: false),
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
                      reservedSize: 26,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.round();
                        if (index < 0 || index >= weeks.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            formatShortDate(weeks[index].weekStart, ar: ar),
                            style: const TextStyle(
                                fontSize: 10, color: K.muted),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (final index in withData)
                        FlSpot(index.toDouble(), weeks[index].accuracy * 100),
                    ],
                    isCurved: true,
                    curveSmoothness: 0.25,
                    color: K.blue,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: K.blue.withValues(alpha: 0.10),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(
              'Weeks without sessions are left out of the line.',
              'الأسابيع اللي مفيش فيها جلسات مش ظاهرة على الخط.',
            ),
            style: const TextStyle(fontSize: 10.5, color: K.muted),
          ),
        ],
      ),
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({required this.weeks});

  final List<WeeklyProgress> weeks;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final maxTotal = weeks.fold<int>(
        0, (value, week) => math.max(value, week.completed + week.missed));
    final maxY = math.max(2, maxTotal + 1).toDouble();

    return kCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Session attendance', 'حضور الجلسات'),
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: K.navy),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr('Completed against missed, per week',
                          'المكتمل مقابل الفائت كل أسبوع'),
                      style:
                          const TextStyle(fontSize: 11.5, color: K.muted),
                    ),
                  ],
                ),
              ),
              _Legend(color: K.green, label: context.tr('Completed', 'مكتملة')),
              const SizedBox(width: 10),
              _Legend(
                  color: K.red.withValues(alpha: 0.55),
                  label: context.tr('Missed', 'فائتة')),
            ],
          ),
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
                        if (index < 0 || index >= weeks.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            formatShortDate(weeks[index].weekStart, ar: ar),
                            style: const TextStyle(
                                fontSize: 10, color: K.muted),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < weeks.length; i++)
                    BarChartGroupData(
                      x: i,
                      barsSpace: 3,
                      barRods: [
                        BarChartRodData(
                          toY: weeks[i].completed.toDouble(),
                          width: 10,
                          color: K.green,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        BarChartRodData(
                          toY: weeks[i].missed.toDouble(),
                          width: 10,
                          color: K.red.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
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
