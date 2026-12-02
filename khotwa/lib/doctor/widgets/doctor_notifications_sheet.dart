import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/khotwa_store.dart';
import '../../core/l10n.dart';
import '../../core/models/app_notification.dart';
import '../../shared/widgets/empty_state.dart';
import '../../theme.dart';

/// Doctor notification centre: new requests, approvals, missed sessions, pain.
Future<void> showDoctorNotificationsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: K.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _DoctorNotificationsSheet(),
  );
}

class _DoctorNotificationsSheet extends StatelessWidget {
  const _DoctorNotificationsSheet();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final items = store.doctorNotifications;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                  color: K.navy.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: Text(
                  context.tr('Notifications', 'الإشعارات'),
                  style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: K.navy),
                ),
              ),
              TextButton(
                onPressed: store.unreadDoctorNotifications == 0
                    ? null
                    : store.markAllDoctorNotificationsRead,
                child: Text(context.tr('Mark all read', 'قراءة الكل')),
              ),
            ]),
            const SizedBox(height: 4),
            if (items.isEmpty)
              EmptyState(
                icon: Icons.notifications_none_rounded,
                title: context.tr('You are all caught up', 'مفيش إشعارات جديدة'),
                message: context.tr(
                  'New requests, approvals and alerts land here.',
                  'الطلبات الجديدة والاعتمادات والتنبيهات بتظهر هنا.',
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: Color(0xFFEDF1F6)),
                  itemBuilder: (context, index) =>
                      _NotificationTile(notification: items[index]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final store = context.read<KhotwaStore>();
    final accent = _accentFor(notification.kind);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: () => store.markDoctorNotificationRead(notification.id),
      leading: CircleAvatar(
        backgroundColor: accent.withValues(alpha: 0.12),
        child: Icon(_iconFor(notification.kind), color: accent, size: 19),
      ),
      title: Row(children: [
        Expanded(
          child: Text(
            context.tr(notification.titleEn, notification.titleAr),
            style: TextStyle(
              fontSize: 13.5,
              fontWeight:
                  notification.read ? FontWeight.w600 : FontWeight.w800,
              color: K.navy,
            ),
          ),
        ),
        if (!notification.read)
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(color: K.blue, shape: BoxShape.circle),
          ),
      ]),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Text(
          context.tr(notification.bodyEn, notification.bodyAr),
          style: const TextStyle(fontSize: 12, color: K.muted, height: 1.4),
        ),
      ),
      trailing: Text(notification.time,
          style: const TextStyle(fontSize: 11, color: K.muted)),
    );
  }

  IconData _iconFor(NotificationKind kind) => switch (kind) {
        NotificationKind.connectionRequest => Icons.person_add_alt_1_rounded,
        NotificationKind.connectionAccepted => Icons.link_rounded,
        NotificationKind.connectionRejected => Icons.person_off_rounded,
        NotificationKind.planPublished => Icons.assignment_turned_in_rounded,
        NotificationKind.planUpdated => Icons.edit_note_rounded,
        NotificationKind.levelApproval => Icons.hourglass_top_rounded,
        NotificationKind.levelUnlocked => Icons.lock_open_rounded,
        NotificationKind.sessionCompleted => Icons.check_circle_outline_rounded,
        NotificationKind.sessionMissed => Icons.event_busy_rounded,
        NotificationKind.painAlert => Icons.healing_rounded,
        NotificationKind.reminder => Icons.alarm_rounded,
        NotificationKind.progress => Icons.insights_rounded,
      };

  Color _accentFor(NotificationKind kind) => switch (kind) {
        NotificationKind.connectionRequest => K.blue,
        NotificationKind.connectionAccepted => K.green,
        NotificationKind.connectionRejected => K.red,
        NotificationKind.planPublished => K.blue,
        NotificationKind.planUpdated => K.amber,
        NotificationKind.levelApproval => K.amber,
        NotificationKind.levelUnlocked => K.green,
        NotificationKind.sessionCompleted => K.green,
        NotificationKind.sessionMissed => K.red,
        NotificationKind.painAlert => K.red,
        NotificationKind.reminder => K.blue,
        NotificationKind.progress => K.green,
      };
}
