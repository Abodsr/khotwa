import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/khotwa_store.dart';
import '../../core/l10n.dart';
import '../../core/models/doctor_insights.dart';
import '../../core/models/patient.dart';
import '../../core/models/treatment_plan.dart';
import '../../theme.dart';

/// One patient in the My Patients list.
///
/// Everything on the card comes from the shared store, so pausing a plan or
/// approving a level updates the badge here without a reload.
class PatientCard extends StatelessWidget {
  const PatientCard({super.key, required this.patient, required this.onOpen});

  final Patient patient;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final plan = store.planFor(patient.id);
    final reasons = store.attentionReasonsFor(patient.id);
    final adherence = store.adherenceFor(patient.id);
    final completion = store.completionFor(patient.id);

    return kCard(
      onTap: onOpen,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: K.navy,
                child: Text(
                  patient.initials,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(patient.nameEn, patient.nameAr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: K.navy,
                          fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr(patient.diagnosisEn, patient.diagnosisAr),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11.5, color: K.muted, height: 1.35),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, color: K.muted, size: 20),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  plan == null
                      ? context.tr('No plan yet', 'مفيش خطة بعد')
                      : context.tr(plan.titleEn, plan.titleAr),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: K.blue),
                ),
              ),
              if (plan != null) ...[
                const SizedBox(width: 8),
                _levelBadge(context, plan),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              statusChip(
                context.tr('${percentLabel(adherence)} adherence',
                    'التزام ${percentLabel(adherence)}'),
                adherence >= 0.75 ? K.green : K.amber,
                icon: Icons.event_available_rounded,
              ),
              if (plan != null && plan.isPaused)
                statusChip(context.tr('Plan paused', 'الخطة متوقفة'), K.amber,
                    icon: Icons.pause_circle_outline_rounded),
              if (plan != null && plan.awaitingLevelApproval)
                statusChip(
                    context.tr('Approval needed', 'محتاج اعتماد'), K.amber,
                    icon: Icons.hourglass_top_rounded),
              for (final reason in reasons)
                statusChip(_reasonLabel(context, reason), K.red,
                    icon: _reasonIcon(reason)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                context.tr('Completion', 'الإتمام'),
                style: const TextStyle(fontSize: 11, color: K.muted),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: completion,
                    minHeight: 7,
                    backgroundColor: K.tint,
                    color: completion >= 1 ? K.green : K.blue,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                percentLabel(completion),
                style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: K.navy),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _levelBadge(BuildContext context, TreatmentPlan plan) {
    final paused = plan.isPaused;
    return statusChip(
      context.tr('Lv ${plan.levelNumber}/${plan.levelCount}',
          'مستوى ${plan.levelNumber}/${plan.levelCount}'),
      paused ? K.amber : K.navy,
      icon: paused ? Icons.pause_rounded : Icons.stairs_rounded,
    );
  }

  String _reasonLabel(BuildContext context, AttentionReason reason) {
    switch (reason) {
      case AttentionReason.missedSessions:
        return context.tr('Missed sessions', 'جلسات فايتة');
      case AttentionReason.lowAccuracy:
        return context.tr('Low accuracy', 'دقة واطية');
      case AttentionReason.painReport:
        return context.tr('Pain reported', 'شكوى ألم');
    }
  }

  IconData _reasonIcon(AttentionReason reason) {
    switch (reason) {
      case AttentionReason.missedSessions:
        return Icons.event_busy_rounded;
      case AttentionReason.lowAccuracy:
        return Icons.show_chart_rounded;
      case AttentionReason.painReport:
        return Icons.healing_rounded;
    }
  }
}
