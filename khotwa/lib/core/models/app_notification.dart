
import 'package:cloud_firestore/cloud_firestore.dart';

/// What a notification is about.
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
  final String? patientId;

  bool read;

  /// Convert notification to Firestore-compatible data.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'titleEn': titleEn,
      'titleAr': titleAr,
      'bodyEn': bodyEn,
      'bodyAr': bodyAr,
      'time': time,
      'kind': kind.name,
      'createdAt':
      createdAt == null ? null : Timestamp.fromDate(createdAt!),
      'read': read,
      'targetTab': targetTab,
      'patientId': patientId,
    };
  }

  /// Create notification from Firestore data.
  factory AppNotification.fromMap(Map<String, dynamic> map) {
    final rawCreatedAt = map['createdAt'];

    return AppNotification(
      id: map['id'] as String? ?? '',
      titleEn: map['titleEn'] as String? ?? '',
      titleAr: map['titleAr'] as String? ?? '',
      bodyEn: map['bodyEn'] as String? ?? '',
      bodyAr: map['bodyAr'] as String? ?? '',
      time: map['time'] as String? ?? '',
      kind: NotificationKind.values.firstWhere(
            (value) => value.name == map['kind'],
        orElse: () => NotificationKind.progress,
      ),
      createdAt: rawCreatedAt is Timestamp
          ? rawCreatedAt.toDate()
          : rawCreatedAt is DateTime
          ? rawCreatedAt
          : null,
      read: map['read'] as bool? ?? false,
      targetTab: map['targetTab'] as int? ?? 1,
      patientId: map['patientId'] as String?,
    );
  }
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
