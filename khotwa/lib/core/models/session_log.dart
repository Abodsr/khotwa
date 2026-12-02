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

/// One scheduled session and what happened to it. Feeds the doctor's charts,
/// adherence numbers and the "needs attention" feed.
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

  /// Form accuracy for this session, 0–1. Zero when no reps were recorded.
  double get accuracy =>
      totalReps == 0 ? 0 : correctReps / totalReps;
}
