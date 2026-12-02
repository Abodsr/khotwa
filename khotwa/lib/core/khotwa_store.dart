import 'package:flutter/foundation.dart';

import 'models/app_notification.dart';
import 'models/connection_request.dart';
import 'models/doctor.dart';
import 'models/doctor_insights.dart';
import 'models/exercise_library.dart';
import 'models/patient.dart';
import 'models/role.dart';
import 'models/session_log.dart';
import 'models/treatment_plan.dart';
import 'sample_data.dart';

/// Outcome of a patient typing a doctor code.
enum ConnectionRequestResult {
  sent,
  invalidCode,
  alreadyPending,
  alreadyConnected,
}

/// The single source of truth for both experiences.
///
/// Doctor screens and patient screens read the same instance, so accepting a
/// request, approving a level or publishing a plan changes both sides in the
/// same frame — no refresh, no logout, no second database.
class KhotwaStore extends ChangeNotifier {
  KhotwaStore.demo() {
    _load(SampleData.build());
  }

  final String currentPatientId = SampleData.currentPatientId;

  late Doctor _doctor;
  final List<Patient> _patients = [];
  final List<ConnectionRequest> _requests = [];
  final List<LibraryExercise> _library = [];
  final List<TreatmentPlan> _plans = [];
  final List<SessionLog> _sessions = [];
  final List<AppNotification> _doctorNotifications = [];
  final List<AppNotification> _patientNotifications = [];
  final Set<String> _completedLibraryIds = {};
  final Map<String, int> _points = {};

  int _patientPoints = 0;
  bool _painReported = false;
  int _notificationSeq = 0;
  Role _role = Role.patient;

  DateTime get _now => DateTime.now();

  void _load(SampleSeed seed) {
    _doctor = seed.doctor;
    _patients
      ..clear()
      ..addAll(seed.patients);
    _requests
      ..clear()
      ..addAll(seed.requests);
    _library
      ..clear()
      ..addAll(seed.library);
    _plans
      ..clear()
      ..addAll(seed.plans);
    _sessions
      ..clear()
      ..addAll(seed.sessions);
    _doctorNotifications
      ..clear()
      ..addAll(seed.doctorNotifications);
    _patientNotifications
      ..clear()
      ..addAll(seed.patientNotifications);
    _completedLibraryIds
      ..clear()
      ..addAll(seed.completedLibraryIds);
    _points
      ..clear()
      ..addAll(seed.pointsByPatient);
    _patientPoints = seed.patientPoints;
    _painReported = false;
  }

  // ------------------------------------------------------------------ role

  Role get role => _role;

  void setRole(Role role) {
    if (_role == role) return;
    _role = role;
    notifyListeners();
  }

  void toggleRole() =>
      setRole(_role == Role.doctor ? Role.patient : Role.doctor);

  // ---------------------------------------------------------------- doctor

  Doctor get doctor => _doctor;

  // -------------------------------------------------------------- patients

  List<Patient> get patients => List.unmodifiable(_patients);

  Patient get currentPatient => patientById(currentPatientId)!;

  Patient? patientById(String id) {
    for (final p in _patients) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<ConnectionRequest> get requests => List.unmodifiable(_requests);

  List<ConnectionRequest> get pendingRequests =>
      _requests.where((r) => r.isPending).toList()
        ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));

  List<ConnectionRequest> get acceptedRequests =>
      _requests.where((r) => r.isAccepted).toList()
        ..sort((a, b) => (b.respondedAt ?? b.requestedAt)
            .compareTo(a.respondedAt ?? a.requestedAt));

  List<ConnectionRequest> get rejectedRequests =>
      _requests.where((r) => r.isRejected).toList()
        ..sort((a, b) => (b.respondedAt ?? b.requestedAt)
            .compareTo(a.respondedAt ?? a.requestedAt));

  int get pendingRequestCount => _requests.where((r) => r.isPending).length;

  ConnectionRequest? requestFor(String patientId) {
    for (final r in _requests) {
      if (r.patientId == patientId) return r;
    }
    return null;
  }

  ConnectionStatus? connectionStatusFor(String patientId) =>
      requestFor(patientId)?.status;

  List<Patient> get connectedPatients => _requests
      .where((r) => r.isAccepted)
      .map((r) => patientById(r.patientId))
      .whereType<Patient>()
      .toList();

  int get connectedPatientCount => connectedPatients.length;

  ConnectionStatus? get currentConnectionStatus =>
      connectionStatusFor(currentPatientId);

  String? get currentRejectionReason =>
      requestFor(currentPatientId)?.rejectionReason;

  /// Patients whose request the doctor has not answered yet.
  List<Patient> get patientsAwaitingApproval => pendingRequests
      .map((r) => patientById(r.patientId))
      .whereType<Patient>()
      .toList();

  // --------------------------------------------------------------- library

  List<LibraryExercise> get library => List.unmodifiable(_library);

  LibraryExercise? libraryExercise(String id) {
    for (final e in _library) {
      if (e.id == id) return e;
    }
    return null;
  }

  List<LibraryExercise> libraryFor(BodyPart part) =>
      _library.where((e) => e.bodyPart == part).toList();

  // ----------------------------------------------------------------- plans

  List<TreatmentPlan> get plans => List.unmodifiable(_plans);

  TreatmentPlan? planFor(String patientId) {
    for (final p in _plans) {
      if (p.patientId == patientId) return p;
    }
    return null;
  }

  /// Plans the doctor is actively running. A plan only counts once the patient
  /// is connected, so a pending request never inflates the dashboard.
  List<TreatmentPlan> get activePlans {
    final connected = connectedPatients.map((p) => p.id).toSet();
    return _plans
        .where((p) => p.isActive && connected.contains(p.patientId))
        .toList();
  }

  int get activePlanCount => activePlans.length;

  TreatmentPlan? get currentPatientPlan => planFor(currentPatientId);

  // -------------------------------------------------------------- sessions

  List<SessionLog> get sessions => List.unmodifiable(_sessions);

  List<SessionLog> sessionsFor(String patientId) => _sessions
      .where((s) => s.patientId == patientId)
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));

  SessionLog? lastSessionFor(String patientId) {
    final list = sessionsFor(patientId);
    return list.isEmpty ? null : list.first;
  }

  // ------------------------------------------------------ doctor analytics

  /// Completed sessions in the last seven days, matching the weekly chart.
  int get completedSessionsThisWeek => _sessions
      .where((s) => s.isCompleted && s.date.isAfter(_weekStart))
      .length;

  DateTime get _weekStart =>
      DateTime(_now.year, _now.month, _now.day)
          .subtract(const Duration(days: 6));

  /// Seven days ending today, oldest first.
  List<DailyCompletion> weeklyCompletion() {
    final start = _weekStart;
    return List.generate(7, (i) {
      final day = DateTime(start.year, start.month, start.day)
          .add(Duration(days: i));
      final daySessions = _sessions.where((s) =>
          s.date.year == day.year &&
          s.date.month == day.month &&
          s.date.day == day.day);
      return DailyCompletion(
        date: day,
        completed: daySessions.where((s) => s.isCompleted).length,
        missed: daySessions.where((s) => s.isMissed).length,
      );
    });
  }

  /// Share of scheduled sessions the patient attended over the last 28 days.
  double adherenceFor(String patientId) {
    final since = _now.subtract(const Duration(days: 28));
    final recent = sessionsFor(patientId).where((s) => s.date.isAfter(since));
    final completed = recent.where((s) => s.isCompleted).length;
    final missed = recent.where((s) => s.isMissed).length;
    final total = completed + missed;
    return total == 0 ? 0 : completed / total;
  }

  double get averageAdherence {
    final list = connectedPatients;
    if (list.isEmpty) return 0;
    final total = list.fold<double>(0, (sum, p) => sum + adherenceFor(p.id));
    return total / list.length;
  }

  double get averageCompletion {
    final list = connectedPatients
        .map((p) => planFor(p.id))
        .whereType<TreatmentPlan>()
        .toList();
    if (list.isEmpty) return 0;
    final total = list.fold<double>(0, (sum, p) => sum + p.completion);
    return total / list.length;
  }

  double completionFor(String patientId) =>
      planFor(patientId)?.completion ?? 0;

  double accuracyFor(String patientId, {int days = 7}) {
    final since = _now.subtract(Duration(days: days));
    final completed = sessionsFor(patientId)
        .where((s) => s.isCompleted && s.date.isAfter(since))
        .toList();
    if (completed.isEmpty) return 0;
    final total =
        completed.fold<double>(0, (sum, s) => sum + s.accuracy);
    return total / completed.length;
  }

  /// Missed sessions in the last [days] days.
  int missedSessionsFor(String patientId, {int days = 7}) {
    final since = _now.subtract(Duration(days: days));
    return sessionsFor(patientId)
        .where((s) => s.isMissed && s.date.isAfter(since))
        .length;
  }

  /// Why this patient needs the doctor today. Empty means nothing to flag.
  ///
  /// Used by the dashboard feed and by the "Needs attention" filter on the
  /// My Patients screen, so the chip and the feed can never disagree.
  List<AttentionReason> attentionReasonsFor(String patientId) {
    final weekAgo = _now.subtract(const Duration(days: 7));
    final recent =
        sessionsFor(patientId).where((s) => s.date.isAfter(weekAgo)).toList();
    final missed = recent.where((s) => s.isMissed).length;
    final accuracy = accuracyFor(patientId);
    final pain =
        recent.any((s) => s.painReported) || _painReportedFor(patientId);

    return <AttentionReason>[
      if (missed >= 2) AttentionReason.missedSessions,
      if (accuracy > 0 && accuracy < 0.75) AttentionReason.lowAccuracy,
      if (pain) AttentionReason.painReport,
    ];
  }

  bool needsAttention(String patientId) =>
      attentionReasonsFor(patientId).isNotEmpty;

  /// Patients with something the doctor should act on today, worst first.
  List<PatientAttention> attentionList() {
    final result = <PatientAttention>[];

    for (final patient in connectedPatients) {
      final reasons = attentionReasonsFor(patient.id);
      if (reasons.isEmpty) continue;

      result.add(PatientAttention(
        patient: patient,
        plan: planFor(patient.id),
        reasons: reasons,
        missedSessions: missedSessionsFor(patient.id),
        accuracy: accuracyFor(patient.id),
        lastSessionAt: lastSessionFor(patient.id)?.date,
      ));
    }

    result.sort((a, b) => b.reasons.length.compareTo(a.reasons.length));
    return result;
  }

  /// Six Monday-aligned weeks of accuracy and attendance for one patient,
  /// oldest first. The Progress Analytics tab plots these two series.
  List<WeeklyProgress> weeklyProgressFor(String patientId, {int weeks = 6}) {
    final today = DateTime(_now.year, _now.month, _now.day);
    final thisMonday = today.subtract(Duration(days: today.weekday - 1));
    final sessions = sessionsFor(patientId);
    final result = <WeeklyProgress>[];

    for (var back = weeks - 1; back >= 0; back--) {
      final start = thisMonday.subtract(Duration(days: back * 7));
      final end = start.add(const Duration(days: 7));
      final week = sessions
          .where((s) => !s.date.isBefore(start) && s.date.isBefore(end))
          .toList();
      final completed =
          week.where((s) => s.status == SessionStatus.completed).toList();
      final accuracy = completed.isEmpty
          ? 0.0
          : completed.fold<double>(0, (sum, s) => sum + s.accuracy) /
              completed.length;

      result.add(WeeklyProgress(
        weekStart: start,
        accuracy: accuracy,
        completed: completed.length,
        missed: week.where((s) => s.isMissed).length,
        interrupted:
            week.where((s) => s.status == SessionStatus.interrupted).length,
      ));
    }
    return result;
  }

  /// Counts of every session status for one patient, all time.
  Map<SessionStatus, int> sessionStatusCounts(String patientId) {
    final counts = <SessionStatus, int>{};
    for (final session in sessionsFor(patientId)) {
      counts.update(session.status, (value) => value + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  int totalCorrectRepsFor(String patientId) => sessionsFor(patientId)
      .fold<int>(0, (sum, session) => sum + session.correctReps);

  int totalIncorrectRepsFor(String patientId) => sessionsFor(patientId)
      .fold<int>(0, (sum, session) => sum + session.incorrectReps);

  bool _painReportedFor(String patientId) {
    if (patientId == currentPatientId) return _painReported;
    return false;
  }

  /// Plans waiting on the doctor before the patient can move to the next level.
  List<LevelApproval> get pendingLevelApprovals {
    final connected = connectedPatients.map((p) => p.id).toSet();
    final result = <LevelApproval>[];
    for (final plan in _plans) {
      if (!plan.awaitingLevelApproval) continue;
      if (!connected.contains(plan.patientId)) continue;
      final patient = patientById(plan.patientId);
      if (patient == null) continue;
      result.add(LevelApproval(
        patient: patient,
        plan: plan,
        levelIndex: plan.activeLevelIndex,
        requestedAt: plan.levelSubmittedAt ?? plan.updatedAt,
        accuracy: accuracyFor(plan.patientId),
      ));
    }
    result.sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
    return result;
  }

  // ------------------------------------------------ doctor notifications

  List<AppNotification> get doctorNotifications =>
      List.unmodifiable(_doctorNotifications);

  int get unreadDoctorNotifications =>
      _doctorNotifications.where((n) => !n.read).length;

  void markDoctorNotificationRead(String id) {
    for (final n in _doctorNotifications) {
      if (n.id == id && !n.read) {
        n.read = true;
        notifyListeners();
        return;
      }
    }
  }

  void markAllDoctorNotificationsRead() {
    var changed = false;
    for (final n in _doctorNotifications) {
      if (!n.read) {
        n.read = true;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  // ---------------------------------------------------- doctor actions

  /// Accepts a request. Returns the patient so the caller can confirm by name.
  Patient? acceptRequest(String requestId) {
    final request = _requestById(requestId);
    if (request == null || !request.isPending) return null;
    request
      ..status = ConnectionStatus.accepted
      ..respondedAt = _now;
    final patient = patientById(request.patientId);

    if (request.patientId == currentPatientId && patient != null) {
      _addPatientNotification(
        kind: NotificationKind.connectionAccepted,
        titleEn: 'Connection approved',
        titleAr: 'تم قبول طلب الاتصال',
        bodyEn:
            '${_doctor.fullNameEn} accepted your request. Your plan is now active.',
        bodyAr:
            '${_doctor.fullNameAr} قبل طلبك. خطتك بقت نشطة الآن.',
        targetTab: 0,
      );
    }
    notifyListeners();
    return patient;
  }

  Patient? rejectRequest(String requestId, {String? reason}) {
    final request = _requestById(requestId);
    if (request == null || !request.isPending) return null;
    final trimmed = reason?.trim();
    request
      ..status = ConnectionStatus.rejected
      ..respondedAt = _now
      ..rejectionReason =
          (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    final patient = patientById(request.patientId);

    if (request.patientId == currentPatientId) {
      _addPatientNotification(
        kind: NotificationKind.connectionRejected,
        titleEn: 'Connection request declined',
        titleAr: 'تم رفض طلب الاتصال',
        bodyEn: trimmed == null || trimmed.isEmpty
            ? '${_doctor.fullNameEn} declined your request.'
            : '${_doctor.fullNameEn} declined your request: $trimmed',
        bodyAr: trimmed == null || trimmed.isEmpty
            ? '${_doctor.fullNameAr} رفض طلبك.'
            : '${_doctor.fullNameAr} رفض طلبك: $trimmed',
        targetTab: 0,
      );
    }
    notifyListeners();
    return patient;
  }

  /// Unlocks the next level for a patient waiting on approval.
  void approveLevel(String patientId) {
    final plan = planFor(patientId);
    if (plan == null || !plan.awaitingLevelApproval) return;
    final approvedLevel = plan.levelNumber;
    plan.unlockNextLevel();

    if (patientId == currentPatientId) {
      _addPatientNotification(
        kind: NotificationKind.levelUnlocked,
        titleEn: 'Level $approvedLevel approved',
        titleAr: 'تم اعتماد المستوى $approvedLevel',
        bodyEn: plan.status == PlanStatus.completed
            ? '${_doctor.fullNameEn} approved your final level. Plan completed!'
            : '${_doctor.fullNameEn} approved Level $approvedLevel. Level ${plan.levelNumber} is unlocked.',
        bodyAr: plan.status == PlanStatus.completed
            ? '${_doctor.fullNameAr} اعتمد مستواك الأخير. الخطة اكتملت!'
            : '${_doctor.fullNameAr} اعتمد المستوى $approvedLevel. المستوى ${plan.levelNumber} اتفتح.',
        targetTab: 1,
      );
    }
    notifyListeners();
  }

  void pausePlan(String patientId) {
    final plan = planFor(patientId);
    if (plan == null || plan.status == PlanStatus.paused) return;
    plan
      ..status = PlanStatus.paused
      ..updatedAt = _now;
    _notifyPlanUpdated(patientId);
    notifyListeners();
  }

  void resumePlan(String patientId) {
    final plan = planFor(patientId);
    if (plan == null || plan.status != PlanStatus.paused) return;
    plan
      ..status = PlanStatus.active
      ..updatedAt = _now;
    _notifyPlanUpdated(patientId);
    notifyListeners();
  }

  /// Edits the parts of an active plan the doctor can change from the patient
  /// profile: title, description, weekly schedule and the progression rule.
  ///
  /// Levels and exercises are rebuilt by the plan builder in Step 4; this keeps
  /// the edit small and pushes a "plan updated" alert to the patient app.
  void updatePlanSettings({
    required String patientId,
    String? titleEn,
    String? titleAr,
    String? descriptionEn,
    String? descriptionAr,
    Set<int>? scheduleDays,
    ProgressionRule? progressionRule,
  }) {
    final plan = planFor(patientId);
    if (plan == null) return;

    final newTitleEn = titleEn?.trim();
    final newTitleAr = titleAr?.trim();
    if (newTitleEn != null && newTitleEn.isNotEmpty) plan.titleEn = newTitleEn;
    if (newTitleAr != null && newTitleAr.isNotEmpty) plan.titleAr = newTitleAr;
    if (descriptionEn != null) plan.descriptionEn = descriptionEn.trim();
    if (descriptionAr != null) plan.descriptionAr = descriptionAr.trim();
    if (scheduleDays != null && scheduleDays.isNotEmpty) {
      plan.scheduleDays = Set<int>.from(scheduleDays);
    }
    if (progressionRule != null) plan.progressionRule = progressionRule;
    plan.updatedAt = _now;

    _notifyPlanUpdated(patientId);
    notifyListeners();
  }

  bool isPlanPaused(String patientId) =>
      planFor(patientId)?.status == PlanStatus.paused;

  /// Publishing from the plan builder (Step 4) replaces the patient's plan and
  /// pushes it to the patient side instantly.
  void publishPlan(TreatmentPlan plan) {
    _plans.removeWhere((p) => p.patientId == plan.patientId);
    plan
      ..status = PlanStatus.active
      ..updatedAt = _now;
    _plans.add(plan);

    if (plan.patientId == currentPatientId) {
      _addPatientNotification(
        kind: NotificationKind.planPublished,
        titleEn: 'New treatment plan published',
        titleAr: 'تم نشر خطة علاج جديدة',
        bodyEn:
            '${_doctor.fullNameEn} published "${plan.titleEn}". Open My Plan to see it.',
        bodyAr:
            '${_doctor.fullNameAr} نشر "${plan.titleAr}". افتح خطتي لتشوفها.',
        targetTab: 1,
      );
    }
    notifyListeners();
  }

  void _notifyPlanUpdated(String patientId) {
    if (patientId != currentPatientId) return;
    final plan = planFor(patientId);
    if (plan == null) return;
    _addPatientNotification(
      kind: NotificationKind.planUpdated,
      titleEn: 'Treatment plan updated by doctor',
      titleAr: 'تم تحديث خطة العلاج بواسطة الدكتور',
      bodyEn: plan.status == PlanStatus.paused
          ? '${_doctor.fullNameEn} paused "${plan.titleEn}". It will resume on his review.'
          : '${_doctor.fullNameEn} updated "${plan.titleEn}".',
      bodyAr: plan.status == PlanStatus.paused
          ? '${_doctor.fullNameAr} أوقف "${plan.titleAr}" مؤقتًا لحد ما يراجعها.'
          : '${_doctor.fullNameAr} حدّث "${plan.titleAr}".',
      targetTab: 1,
    );
  }

  ConnectionRequest? _requestById(String id) {
    for (final r in _requests) {
      if (r.id == id) return r;
    }
    return null;
  }

  // ---------------------------------------------------- patient actions

  /// Called from the patient's doctor-code screen.
  ConnectionRequestResult sendConnectionRequest({
    required String code,
    String? note,
  }) {
    if (!_doctor.acceptsCode(code)) {
      return ConnectionRequestResult.invalidCode;
    }
    final existing = requestFor(currentPatientId);
    if (existing != null && existing.isAccepted) {
      return ConnectionRequestResult.alreadyConnected;
    }
    if (existing != null && existing.isPending) {
      return ConnectionRequestResult.alreadyPending;
    }

    final patient = currentPatient;
    final trimmed = note?.trim();
    final hasNote = trimmed != null && trimmed.isNotEmpty;

    _requests.removeWhere((r) => r.patientId == currentPatientId);
    _requests.add(ConnectionRequest(
      id: 'req-$currentPatientId-${_now.millisecondsSinceEpoch}',
      patientId: currentPatientId,
      requestedAt: _now,
      noteEn: hasNote ? trimmed : patient.diagnosisEn,
      noteAr: hasNote ? trimmed : patient.diagnosisAr,
    ));

    _addDoctorNotification(
      kind: NotificationKind.connectionRequest,
      patientId: currentPatientId,
      titleEn: 'New connection request',
      titleAr: 'طلب اتصال جديد',
      bodyEn:
          '${patient.nameEn}, ${patient.age}, asked to connect with code ${_doctor.code}.',
      bodyAr:
          '${patient.nameAr}، ${patient.age} سنة، طلب الاتصال بكود ${_doctor.code}.',
    );
    notifyListeners();
    return ConnectionRequestResult.sent;
  }

  /// Withdraws a pending request, so the demo can be replayed without a reset.
  void cancelConnectionRequest() {
    final existing = requestFor(currentPatientId);
    if (existing == null || !existing.isPending) return;
    _requests.remove(existing);
    notifyListeners();
  }

  /// Records one completed exercise for the patient and advances the level
  /// when the whole level is done.
  ///
  /// When [correctReps] is provided (from an AI session), a [SessionLog] entry
  /// is also recorded so the doctor's history and analytics update live.
  void completeExercise({
    required String libraryId,
    required int points,
    int? correctReps,
    int? incorrectReps,
  }) {
    final plan = currentPatientPlan;
    final isNew = _completedLibraryIds.add(libraryId);
    if (isNew) {
      _points.update(currentPatientId, (value) => value + points,
          ifAbsent: () => points);
      _patientPoints = _points[currentPatientId] ?? _patientPoints;
    }

    if (correctReps != null) {
      _sessions.insert(
        0,
        SessionLog(
          id: 'sess-ai-${_now.millisecondsSinceEpoch}-${++_notificationSeq}',
          patientId: currentPatientId,
          date: _now,
          status: SessionStatus.completed,
          correctReps: correctReps,
          incorrectReps: incorrectReps ?? 0,
          levelIndex: plan?.activeLevelIndex ?? 0,
        ),
      );
    }

    if (plan == null) {
      notifyListeners();
      return;
    }

    for (final exercise in plan.activeLevel.exercises) {
      if (exercise.libraryId == libraryId) {
        plan.markExerciseDone(exercise.id);
        break;
      }
    }

    if (plan.isActiveLevelComplete && !plan.awaitingLevelApproval) {
      if (plan.progressionRule == ProgressionRule.automatic) {
        final finished = plan.levelNumber;
        plan.unlockNextLevel();
        _addPatientNotification(
          kind: NotificationKind.levelUnlocked,
          titleEn: 'Level $finished complete',
          titleAr: 'المستوى $finished اكتمل',
          bodyEn: 'Level ${plan.levelNumber} unlocked automatically. Keep going!',
          bodyAr: 'المستوى ${plan.levelNumber} اتفتح تلقائيًا. كمّل!',
          targetTab: 1,
        );
      } else {
        plan
          ..awaitingLevelApproval = true
          ..levelSubmittedAt = _now;
        _addDoctorNotification(
          kind: NotificationKind.levelApproval,
          patientId: currentPatientId,
          titleEn: 'Level approval required',
          titleAr: 'مطلوب اعتماد مستوى',
          bodyEn:
              '${currentPatient.nameEn} finished Level ${plan.levelNumber} and is waiting for your review.',
          bodyAr:
              '${currentPatient.nameAr} خلص المستوى ${plan.levelNumber} ومستني مراجعتك.',
        );
        _addPatientNotification(
          kind: NotificationKind.levelApproval,
          titleEn: 'Level submitted for approval',
          titleAr: 'تم إرسال المستوى للاعتماد',
          bodyEn:
              'Level ${plan.levelNumber} sent to ${_doctor.fullNameEn}. It unlocks once approved.',
          bodyAr:
              'المستوى ${plan.levelNumber} اتبعت لـ ${_doctor.fullNameAr}. بيتفتح بعد الموافقة.',
          targetTab: 1,
        );
      }
    }
    notifyListeners();
  }

  void reportPain({String? note, int? correctReps, int? incorrectReps}) {
    if (!_painReported) _painReported = true;
    final patient = currentPatient;
    if (correctReps != null) {
      _sessions.insert(
        0,
        SessionLog(
          id: 'sess-pain-${_now.millisecondsSinceEpoch}-${++_notificationSeq}',
          patientId: currentPatientId,
          date: _now,
          status: SessionStatus.interrupted,
          correctReps: correctReps,
          incorrectReps: incorrectReps ?? 0,
          levelIndex: currentPatientPlan?.activeLevelIndex ?? 0,
          painReported: true,
          painNote: note ?? 'Reported pain during AI exercise session.',
        ),
      );
    }
    _addDoctorNotification(
      kind: NotificationKind.painAlert,
      patientId: currentPatientId,
      titleEn: 'Pain reported',
      titleAr: 'تم تسجيل ألم',
      bodyEn: '${patient.nameEn} reported pain during a session.',
      bodyAr: '${patient.nameAr} سجّل ألم أثناء الجلسة.',
    );
    _addPatientNotification(
      kind: NotificationKind.painAlert,
      titleEn: 'Pain reported',
      titleAr: 'تم تسجيل ألم',
      bodyEn: '${_doctor.fullNameEn} has been notified about your discomfort.',
      bodyAr: 'تم إبلاغ ${_doctor.fullNameAr} بإحساسك بالألم.',
      targetTab: 0,
    );
    notifyListeners();
  }

  /// Total points a patient has earned. The doctor profile shows this, and the
  /// patient app reads its own entry through [patientPoints].
  int pointsFor(String patientId) => _points[patientId] ?? 0;

  int get patientPoints => _points[currentPatientId] ?? _patientPoints;

  bool get painReported => _painReported;

  Set<String> get completedLibraryIds =>
      Set.unmodifiable(_completedLibraryIds);

  bool isExerciseDone(String libraryId) =>
      _completedLibraryIds.contains(libraryId);

  /// True while the patient's finished level waits for the doctor.
  bool get levelAwaitingApproval =>
      currentPatientPlan?.awaitingLevelApproval ?? false;

  double get currentPlanCompletion => currentPatientPlan?.completion ?? 0;

  double get currentPatientAdherence => adherenceFor(currentPatientId);

  List<AppNotification> get patientNotifications =>
      List.unmodifiable(_patientNotifications);

  int get unreadPatientNotifications =>
      _patientNotifications.where((n) => !n.read).length;

  void markPatientNotificationRead(String id) {
    for (final n in _patientNotifications) {
      if (n.id == id && !n.read) {
        n.read = true;
        notifyListeners();
        return;
      }
    }
  }

  void markAllPatientNotificationsRead() {
    var changed = false;
    for (final n in _patientNotifications) {
      if (!n.read) {
        n.read = true;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  /// Back to the seeded story, in patient view.
  void resetDemo() {
    _load(SampleData.build());
    _role = Role.patient;
    notifyListeners();
  }

  // ---------------------------------------------------------- notifications

  void _addDoctorNotification({
    required NotificationKind kind,
    required String titleEn,
    required String titleAr,
    required String bodyEn,
    required String bodyAr,
    String? patientId,
  }) {
    final now = _now;
    _doctorNotifications.insert(
      0,
      AppNotification(
        id: 'dn-auto-${++_notificationSeq}',
        titleEn: titleEn,
        titleAr: titleAr,
        bodyEn: bodyEn,
        bodyAr: bodyAr,
        time: relativeTimeLabel(now, now: now),
        createdAt: now,
        kind: kind,
        patientId: patientId,
      ),
    );
  }

  void _addPatientNotification({
    required NotificationKind kind,
    required String titleEn,
    required String titleAr,
    required String bodyEn,
    required String bodyAr,
    int targetTab = 0,
  }) {
    final now = _now;
    _patientNotifications.insert(
      0,
      AppNotification(
        id: 'pn-auto-${++_notificationSeq}',
        titleEn: titleEn,
        titleAr: titleAr,
        bodyEn: bodyEn,
        bodyAr: bodyAr,
        time: relativeTimeLabel(now, now: now),
        createdAt: now,
        kind: kind,
        targetTab: targetTab,
      ),
    );
  }
}
