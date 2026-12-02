import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/khotwa_store.dart';
import '../../core/l10n.dart';
import '../../core/models/app_notification.dart';
import '../../core/models/patient.dart';
import '../../core/models/treatment_plan.dart';
import '../../theme.dart';

/// The summary header of the detailed patient profile: who the patient is,
/// their connection status and the three numbers the brief asks for — total
/// points, adherence rate and plan completion.
class PatientProfileHeader extends StatelessWidget {
  const PatientProfileHeader({super.key, required this.patient});

  final Patient patient;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final plan = store.planFor(patient.id);
    final connectedSince = store.requestFor(patient.id)?.respondedAt;

    final identity = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 27,
          backgroundColor: K.navy,
          child: Text(
            patient.initials,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 17),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(patient.nameEn, patient.nameAr),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 19, fontWeight: FontWeight.w800, color: K.navy),
              ),
              const SizedBox(height: 3),
              Text(
                context.tr(
                  '${patient.age} years • ${patient.gender == Gender.male ? 'Male' : 'Female'}',
                  '${patient.age} سنة • ${patient.gender == Gender.male ? 'ذكر' : 'أنثى'}',
                ),
                style: const TextStyle(fontSize: 12, color: K.muted),
              ),
              const SizedBox(height: 6),
              Text(
                context.tr(patient.diagnosisEn, patient.diagnosisAr),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12.5, color: K.text, height: 1.4),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  statusChip(context.tr('Connected', 'متصل'), K.green,
                      icon: Icons.link_rounded),
                  if (connectedSince != null)
                    statusChip(
                      context.tr(
                        'Since ${relativeTimeLabel(connectedSince)} ago',
                        'من ${relativeTimeLabel(connectedSince)}',
                      ),
                      K.muted,
                      icon: Icons.schedule_rounded,
                    ),
                  if (plan != null)
                    statusChip(
                      context.tr(plan.status.labelEn, plan.status.labelAr),
                      switch (plan.status) {
                        PlanStatus.active => K.blue,
                        PlanStatus.paused => K.amber,
                        PlanStatus.completed => K.green,
                        PlanStatus.draft => K.muted,
                      },
                      icon: switch (plan.status) {
                        PlanStatus.active => Icons.play_circle_outline_rounded,
                        PlanStatus.paused => Icons.pause_circle_outline_rounded,
                        PlanStatus.completed => Icons.verified_rounded,
                        PlanStatus.draft => Icons.edit_note_rounded,
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    final stats = Row(
      children: [
        _Stat(
          value: '${store.pointsFor(patient.id)}',
          label: context.tr('Total points', 'مجموع النقاط'),
          icon: Icons.stars_rounded,
          color: K.amber,
        ),
        const SizedBox(width: 10),
        _Stat(
          value: percentLabel(store.adherenceFor(patient.id)),
          label: context.tr('Adherence', 'الالتزام'),
          icon: Icons.event_available_rounded,
          color: K.green,
        ),
        const SizedBox(width: 10),
        _Stat(
          value: percentLabel(store.completionFor(patient.id)),
          label: context.tr('Completion', 'الإتمام'),
          icon: Icons.trending_up_rounded,
          color: K.blue,
        ),
      ],
    );

    return kCard(
      padding: const EdgeInsets.all(18),
      child: LayoutBuilder(builder: (context, constraints) {
        if (constraints.maxWidth >= 720) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: identity),
              const SizedBox(width: 20),
              SizedBox(width: 330, child: stats),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            identity,
            const SizedBox(height: 16),
            stats,
          ],
        );
      }),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: K.bg,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5, color: K.muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: K.navy),
            ),
          ],
        ),
      ),
    );
  }
}
