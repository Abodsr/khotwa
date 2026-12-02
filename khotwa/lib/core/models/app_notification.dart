/// What a notification is about. The doctor side groups and routes by kind;
/// the patient side keeps the legacy [AppNotification.targetTab] routing.
enum NotificationKind {
  connectionRequest,
  connectionAccepted,
  connectionRejected,
  planPublished,
  planUpdated,
  levelApproval,
  levelUnlocked,
  sessionCompleted,
  sessionMissed,
  painAlert,
  reminder,
  progress,
}

/// In-app notification shown in either role's bell.
///
/// [time] stays a short label ("2m", "1h", "Yesterday") because that is what
/// the patient notification sheet already renders; [createdAt] is kept for
/// ordering and future formatting.
class AppNotification {
  AppNotification({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.bodyEn,
    required this.bodyAr,
    required this.time,
    this.kind = NotificationKind.progress,
    this.createdAt,
    this.read = false,
    this.targetTab = 1,
    this.patientId,
  });

  final String id;
  final String titleEn;
  final String titleAr;
  final String bodyEn;
  final String bodyAr;
  final String time;
  final NotificationKind kind;
  final DateTime? createdAt;
  final int targetTab;

  /// Set when the notification is about a specific patient (doctor side).
  final String? patientId;

  bool read;
}

/// Short, language-neutral age label used by both notification lists.
String relativeTimeLabel(DateTime when, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final diff = reference.difference(when);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays == 1) return '1d';
  return '${diff.inDays}d';
}
