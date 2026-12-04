
import 'package:cloud_firestore/cloud_firestore.dart';

enum SessionStatus { completed, missed, interrupted }

extension SessionStatusLabel on SessionStatus {
  String get labelEn => switch (this) {
    SessionStatus.completed => 'Completed',
    SessionStatus.missed => 'Missed',
    SessionStatus.interrupted => 'Interrupted',
  };

  String get labelAr => switch (this) {
    SessionStatus.completed => 'مكتملة',
    SessionStatus.missed => 'فائتة',
    SessionStatus.interrupted => 'متوقفة',
  };
}

/// One scheduled session and what happened to it.
class SessionLog {
  const SessionLog({
    required this.id,
    required this.patientId,
    required this.date,
    required this.status,
    this.correctReps = 0,
    this.incorrectReps = 0,
    this.levelIndex = 0,
    this.painReported = false,
    this.painNote,
  });

  final String id;
  final String patientId;
  final DateTime date;
  final SessionStatus status;
  final int correctReps;
  final int incorrectReps;
  final int levelIndex;
  final bool painReported;
  final String? painNote;

  bool get isCompleted => status == SessionStatus.completed;
  bool get isMissed => status == SessionStatus.missed;

  int get totalReps => correctReps + incorrectReps;

  /// Form accuracy for this session, 0–1.
  double get accuracy =>
      totalReps == 0 ? 0 : correctReps / totalReps;

  /// Convert session to Firestore-compatible data.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'date': Timestamp.fromDate(date),
      'status': status.name,
      'correctReps': correctReps,
      'incorrectReps': incorrectReps,
      'levelIndex': levelIndex,
      'painReported': painReported,
      'painNote': painNote,
    };
  }

  /// Create session from Firestore data.
  factory SessionLog.fromMap(Map<String, dynamic> map) {
    final rawDate = map['date'];

    return SessionLog(
      id: map['id'] as String? ?? '',
      patientId: map['patientId'] as String? ?? '',
      date: rawDate is Timestamp
          ? rawDate.toDate()
          : rawDate is DateTime
          ? rawDate
          : DateTime.now(),
      status: SessionStatus.values.firstWhere(
            (value) => value.name == map['status'],
        orElse: () => SessionStatus.interrupted,
      ),
      correctReps: (map['correctReps'] as num?)?.toInt() ?? 0,
      incorrectReps: (map['incorrectReps'] as num?)?.toInt() ?? 0,
      levelIndex: (map['levelIndex'] as num?)?.toInt() ?? 0,
      painReported: map['painReported'] as bool? ?? false,
      painNote: map['painNote'] as String?,
    );
  }
}
