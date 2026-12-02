import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/l10n.dart';
import '../../core/models/doctor_insights.dart';
import '../../theme.dart';
import '../../shared/widgets/empty_state.dart';
import '../patient_profile_screen.dart';

/// "Patients requiring attention": missed sessions, low accuracy, pain alerts.
class AttentionFeed extends StatelessWidget {
  const AttentionFeed({super.key, required this.items});

  final List<PatientAttention> items;

  @override
  Widget build(BuildContext context) {
    return kCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(
              context.tr('Patients requiring attention', 'مرضى محتاجين متابعة'),
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: K.navy),
            ),
          ),
          if (items.isNotEmpty)
            statusChip('${items.length}', K.red, icon: Icons.priority_high_rounded),
        ]),
        const SizedBox(height: 6),
        if (items.isEmpty)
          EmptyState(
            compact: true,
            icon: Icons.check_circle_outline_rounded,
            title: context.tr('Everyone is on track', 'كل المرضى ماشيين كويس'),
            message: context.tr(
              'No missed sessions, low accuracy or pain reports this week.',
              'مفيش جلسات فائتة أو دقة واطية أو شكاوى ألم الأسبوع ده.',
            ),
          )
        else
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Color(0xFFEDF1F6)),
            _AttentionRow(item: items[i]),
          ],
      ]),
    );
  }
}

class _AttentionRow extends StatelessWidget {
  const _AttentionRow({required this.item});

  final PatientAttention item;

  @override
  Widget build(BuildContext context) {
    final patient = item.patient;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => PatientProfileScreen(patientId: patient.id),
          )),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: K.navy,
            child: Text(patient.initials,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                context.tr(patient.nameEn, patient.nameAr),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: K.navy, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                context.tr(patient.diagnosisEn, patient.diagnosisAr),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, color: K.muted),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final reason in item.reasons) _reasonChip(context, reason, item),
              ]),
            ]),
          ),
          const SizedBox(width: 6),
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Icon(Icons.chevron_right_rounded, color: K.muted, size: 20),
          ),
        ]),
      ),
    );
  }

  Widget _reasonChip(
      BuildContext context, AttentionReason reason, PatientAttention item) {
    switch (reason) {
      case AttentionReason.missedSessions:
        return statusChip(
          context.tr('${item.missedSessions} missed this week',
              '${item.missedSessions} جلسات فايتة الأسبوع ده'),
          K.red,
          icon: Icons.event_busy_rounded,
        );
      case AttentionReason.lowAccuracy:
        return statusChip(
          context.tr('Accuracy ${percentLabel(item.accuracy)}',
              'الدقة ${percentLabel(item.accuracy)}'),
          K.amber,
          icon: Icons.show_chart_rounded,
        );
      case AttentionReason.painReport:
        return statusChip(
          context.tr('Pain reported', 'شكوى ألم'),
          K.red,
          icon: Icons.healing_rounded,
        );
    }
  }
}
