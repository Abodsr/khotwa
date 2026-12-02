import 'patient.dart';
import 'treatment_plan.dart';

/// One bar pair in the doctor's weekly completion chart.
class DailyCompletion {
  const DailyCompletion({
    required this.date,
    required this.completed,
    required this.missed,
  });

  final DateTime date;
  final int completed;
  final int missed;

  int get total => completed + missed;
}

enum AttentionReason { missedSessions, lowAccuracy, painReport }

/// A patient the doctor should look at today, with the reason why.
class PatientAttention {
  const PatientAttention({
    required this.patient,
    required this.plan,
    required this.reasons,
    required this.missedSessions,
    required this.accuracy,
    required this.lastSessionAt,
  });

  final Patient patient;
  final TreatmentPlan? plan;
  final List<AttentionReason> reasons;
  final int missedSessions;

  /// Average form accuracy over the last week, 0–1. Zero when no data.
  final double accuracy;
  final DateTime? lastSessionAt;
}

/// A level the patient finished that is waiting for the doctor's approval.
class LevelApproval {
  const LevelApproval({
    required this.patient,
    required this.plan,
    required this.levelIndex,
    required this.requestedAt,
    required this.accuracy,
  });

  final Patient patient;
  final TreatmentPlan plan;
  final int levelIndex;
  final DateTime requestedAt;
  final double accuracy;

  int get levelNumber => levelIndex + 1;
}

/// One week of a single patient's history, used by the Progress Analytics tab.
///
/// [accuracy] averages the completed sessions of the week; [completed] and
/// [missed] are the attendance numbers the attendance chart plots.
class WeeklyProgress {
  const WeeklyProgress({
    required this.weekStart,
    required this.accuracy,
    required this.completed,
    required this.missed,
    required this.interrupted,
  });

  /// Monday of the week this bucket covers.
  final DateTime weekStart;
  final double accuracy;
  final int completed;
  final int missed;
  final int interrupted;

  /// Sessions that were actually scheduled and answered (missed counts).
  int get attended => completed;

  int get scheduled => completed + missed;

  bool get hasData => scheduled > 0;

  /// Share of scheduled sessions the patient completed that week, 0–1.
  double get attendance => scheduled == 0 ? 0 : completed / scheduled;
}
