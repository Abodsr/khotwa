import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/l10n.dart';
import '../../theme.dart';

/// Average adherence as a donut, with overall plan completion underneath.
class AdherenceOverview extends StatelessWidget {
  const AdherenceOverview({
    super.key,
    required this.adherence,
    required this.completion,
    required this.patientCount,
  });

  final double adherence;
  final double completion;
  final int patientCount;

  @override
  Widget build(BuildContext context) {
    final clampedAdherence = adherence.clamp(0.0, 1.0);
    final clampedCompletion = completion.clamp(0.0, 1.0);

    return kCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          context.tr('Adherence & completion', 'الالتزام وإتمام الخطة'),
          style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w800, color: K.navy),
        ),
        const SizedBox(height: 2),
        Text(
          context.tr('Across $patientCount connected patients',
              'على $patientCount مريض متصل'),
          style: const TextStyle(fontSize: 11.5, color: K.muted),
        ),
        const SizedBox(height: 16),
        Row(children: [
          SizedBox(
            width: 104,
            height: 104,
            child: Stack(alignment: Alignment.center, children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 0,
                  centerSpaceRadius: 40,
                  startDegreeOffset: -90,
                  sections: [
                    PieChartSectionData(
                      value: clampedAdherence * 100,
                      color: K.blue,
                      radius: 11,
                      showTitle: false,
                    ),
                    PieChartSectionData(
                      value: (1 - clampedAdherence) * 100,
                      color: K.tint,
                      radius: 11,
                      showTitle: false,
                    ),
                  ],
                ),
              ),
              Text(
                percentLabel(clampedAdherence),
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w800, color: K.navy),
              ),
            ]),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('Average adherence', 'متوسط الالتزام'),
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w700, color: K.navy),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'Sessions attended out of sessions scheduled in the last 4 weeks.',
                    'الجلسات اللي اتعملت من إجمالي الجلسات المقررة في آخر 4 أسابيع.',
                  ),
                  style: const TextStyle(
                      fontSize: 11, color: K.muted, height: 1.4),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Text(
                    context.tr('Plan completion', 'إتمام الخطة'),
                    style: const TextStyle(fontSize: 11.5, color: K.muted),
                  ),
                  const Spacer(),
                  Text(
                    percentLabel(clampedCompletion),
                    style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: K.navy),
                  ),
                ]),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: clampedCompletion,
                    minHeight: 8,
                    backgroundColor: K.tint,
                    color: K.navy,
                  ),
                ),
              ],
            ),
          ),
        ]),
      ]),
    );
  }
}
