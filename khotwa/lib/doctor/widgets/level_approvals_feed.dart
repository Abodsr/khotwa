import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/khotwa_store.dart';
import '../../core/l10n.dart';
import '../../core/models/app_notification.dart';
import '../../core/models/doctor_insights.dart';
import '../../theme.dart';
import '../../shared/widgets/empty_state.dart';
import '../patient_profile_screen.dart';

/// Quick-review cards for patients waiting to unlock their next level.
class LevelApprovalsFeed extends StatelessWidget {
  const LevelApprovalsFeed({super.key, required this.items});

  final List<LevelApproval> items;

  @override
  Widget build(BuildContext context) {
    return kCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(
              context.tr('Pending level approvals', 'مستويات مستنية اعتمادك'),
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: K.navy),
            ),
          ),
          if (items.isNotEmpty)
            statusChip('${items.length}', K.amber,
                icon: Icons.hourglass_top_rounded),
        ]),
        const SizedBox(height: 10),
        if (items.isEmpty)
          EmptyState(
            compact: true,
            icon: Icons.verified_outlined,
            title: context.tr('No levels waiting', 'مفيش مستويات مستنية'),
            message: context.tr(
              'Finished levels show up here when a plan needs your approval.',
              'المستويات اللي بتخلص بتظهر هنا لما الخطة تحتاج موافقتك.',
            ),
          )
        else
          for (final item in items) ...[
            _ApprovalCard(item: item),
            const SizedBox(height: 10),
          ],
      ]),
    );
  }
}

class _ApprovalCard extends StatelessWidget {
  const _ApprovalCard({required this.item});

  final LevelApproval item;

  @override
  Widget build(BuildContext context) {
    final patient = item.patient;
    final nextLevel = item.levelIndex + 2;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: K.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: K.amber.withValues(alpha: 0.28)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: K.amber.withValues(alpha: 0.16),
            child: Text(patient.initials,
                style: const TextStyle(
                    color: K.amber,
                    fontWeight: FontWeight.w800,
                    fontSize: 12)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                context.tr(patient.nameEn, patient.nameAr),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: K.navy, fontSize: 13.5),
              ),
              const SizedBox(height: 2),
              Text(
                context.tr(
                  'Level ${item.levelNumber} of ${item.plan.levelCount} finished ${relativeTimeLabel(item.requestedAt)} ago',
                  'المستوى ${item.levelNumber} من ${item.plan.levelCount} خلص من ${relativeTimeLabel(item.requestedAt)}',
                ),
                style: const TextStyle(fontSize: 11.5, color: K.muted),
              ),
            ]),
          ),
          if (item.accuracy > 0)
            statusChip(
              context.tr('${percentLabel(item.accuracy)} form',
                  'دقة ${percentLabel(item.accuracy)}'),
              K.green,
              icon: Icons.insights_rounded,
            ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PatientProfileScreen(patientId: patient.id),
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Text(context.tr('Review', 'مراجعة'),
                  style: const TextStyle(fontSize: 13)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              onPressed: () => _approve(context, patient.id, nextLevel),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              icon: const Icon(Icons.lock_open_rounded, size: 16),
              label: Text(
                context.tr('Approve & unlock', 'اعتمد وافتح'),
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
        ]),
      ]),
    );
  }

  void _approve(BuildContext context, String patientId, int nextLevel) {
    final store = context.read<KhotwaStore>();
    final messenger = ScaffoldMessenger.of(context);
    store.approveLevel(patientId);
    messenger.showSnackBar(SnackBar(
      content: Text(context.tr(
        'Level approved — Level $nextLevel is unlocked on the patient app',
        'تم الاعتماد — المستوى $nextLevel اتفتح في تطبيق المريض',
      )),
      behavior: SnackBarBehavior.floating,
    ));
  }
}
