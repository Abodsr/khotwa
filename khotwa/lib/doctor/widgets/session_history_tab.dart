import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/khotwa_store.dart';
import '../../core/l10n.dart';
import '../../core/models/session_log.dart';
import '../../shared/widgets/empty_state.dart';
import '../../theme.dart';

/// Tab 2 of the patient profile — the chronological session and exercise log.
///
/// Each entry keeps what actually happened: the status, how many reps were
/// correct against incorrect, the form accuracy and any pain the patient
/// reported.
class SessionHistoryTab extends StatefulWidget {
  const SessionHistoryTab({super.key, required this.patientId});

  final String patientId;

  @override
  State<SessionHistoryTab> createState() => _SessionHistoryTabState();
}

class _SessionHistoryTabState extends State<SessionHistoryTab> {
  SessionStatus? _status;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final sessions = store.sessionsFor(widget.patientId);
    final counts = store.sessionStatusCounts(widget.patientId);
    final visible = _status == null
        ? sessions
        : sessions.where((s) => s.status == _status).toList();
    final horizontal = MediaQuery.sizeOf(context).width >= 900 ? 24.0 : 16.0;

    if (sessions.isEmpty) {
      return ListView(
        padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 28),
        children: [
          EmptyState(
            icon: Icons.event_note_outlined,
            title: context.tr('No sessions yet', 'مفيش جلسات بعد'),
            message: context.tr(
              'Sessions appear here once the patient starts the plan.',
              'الجلسات هتظهر هنا أول ما المريض يبدأ الخطة.',
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('Session history', 'سجل الجلسات'),
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800, color: K.navy),
              ),
            ),
            Text(
              context.tr('Newest first', 'الأحدث الأول'),
              style: const TextStyle(fontSize: 11, color: K.muted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _CountTile(
              label: context.tr('Completed', 'مكتملة'),
              value: counts[SessionStatus.completed] ?? 0,
              color: K.green,
              icon: Icons.check_circle_outline_rounded,
            ),
            const SizedBox(width: 8),
            _CountTile(
              label: context.tr('Missed', 'فائتة'),
              value: counts[SessionStatus.missed] ?? 0,
              color: K.red,
              icon: Icons.event_busy_rounded,
            ),
            const SizedBox(width: 8),
            _CountTile(
              label: context.tr('Interrupted', 'متوقفة'),
              value: counts[SessionStatus.interrupted] ?? 0,
              color: K.amber,
              icon: Icons.pause_circle_outline_rounded,
            ),
          ],
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _StatusChip(
                label: context.tr('All (${sessions.length})',
                    'الكل (${sessions.length})'),
                selected: _status == null,
                onTap: () => setState(() => _status = null),
              ),
              for (final status in SessionStatus.values) ...[
                const SizedBox(width: 8),
                _StatusChip(
                  label: context.tr(
                    '${status.labelEn} (${counts[status] ?? 0})',
                    '${status.labelAr} (${counts[status] ?? 0})',
                  ),
                  selected: _status == status,
                  onTap: () => setState(() => _status = status),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (visible.isEmpty)
          EmptyState(
            compact: true,
            icon: Icons.filter_alt_off_rounded,
            title: context.tr('No sessions in this filter',
                'مفيش جلسات في الفلتر ده'),
            message: context.tr(
              'Switch back to All to see the full history.',
              'ارجع لـ الكل عشان تشوف السجل كامل.',
            ),
          )
        else
          for (final session in visible) ...[
            _SessionTile(session: session),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session});

  final SessionLog session;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final color = switch (session.status) {
      SessionStatus.completed => K.green,
      SessionStatus.missed => K.red,
      SessionStatus.interrupted => K.amber,
    };
    final icon = switch (session.status) {
      SessionStatus.completed => Icons.check_circle_rounded,
      SessionStatus.missed => Icons.cancel_rounded,
      SessionStatus.interrupted => Icons.pause_circle_filled_rounded,
    };

    return kCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatLongDate(session.date, ar: ar),
                      style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: K.navy),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr(
                        'Level ${session.levelIndex + 1} • ${session.totalReps} reps',
                        'المستوى ${session.levelIndex + 1} • ${session.totalReps} تكرار',
                      ),
                      style: const TextStyle(fontSize: 11, color: K.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              statusChip(
                context.tr(session.status.labelEn, session.status.labelAr),
                color,
              ),
            ],
          ),
          if (session.status != SessionStatus.missed) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _RepCounter(
                    label: context.tr('Correct', 'صح'),
                    value: session.correctReps,
                    color: K.green,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _RepCounter(
                    label: context.tr('Incorrect', 'غلط'),
                    value: session.incorrectReps,
                    color: K.red,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _RepCounter(
                    label: context.tr('Accuracy', 'الدقة'),
                    value: null,
                    text: percentLabel(session.accuracy),
                    color: session.accuracy >= 0.75 ? K.green : K.amber,
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              context.tr('The patient did not attend this session.',
                  'المريض محضرش الجلسة دي.'),
              style: const TextStyle(fontSize: 11.5, color: K.muted),
            ),
          ],
          if (session.painReported) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: K.red.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: K.red.withValues(alpha: 0.22)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.healing_rounded, size: 16, color: K.red),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      session.painNote == null
                          ? context.tr('Pain reported during this session',
                              'تم تسجيل ألم في الجلسة دي')
                          : context.tr(
                              'Pain reported: ${session.painNote}',
                              'شكوى ألم: ${session.painNote}',
                            ),
                      style: const TextStyle(
                          fontSize: 11.5, color: K.red, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RepCounter extends StatelessWidget {
  const _RepCounter({
    required this.label,
    required this.value,
    required this.color,
    this.text,
  });

  final String label;
  final int? value;
  final String? text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: K.bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, color: K.muted),
          ),
          const SizedBox(height: 3),
          Text(
            text ?? '${value ?? 0}',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: K.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: color),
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
              '$value',
              style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w800, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? K.navy : K.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? K.navy : K.navy.withValues(alpha: 0.12),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : K.navy,
            ),
          ),
        ),
      ),
    );
  }
}
