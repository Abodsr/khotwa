
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
class KhotwaStore extends ChangeNotifier {
  /// Real account constructor.
  ///
  /// Starts with the default exercise library only.
  /// No demo patient, plan, session, points or notifications are loaded.
  KhotwaStore() {
    _doctor = _emptyDoctor();
    _loadDefaultLibrary();
  }

  /// Demo constructor. Used only by the demo entry.
  KhotwaStore.demo() {
    _load(SampleData.build());
    _isDemo = true;
    _currentPatientId = SampleData.currentPatientId;
  }

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  String _currentPatientId = '';
  String? _doctorId;

  bool _isDemo = false;
  bool _isLoading = false;

  String get currentPatientId => _currentPatientId;
  String? get doctorId => _doctorId;
  bool get isDemo => _isDemo;
  bool get isLoading => _isLoading;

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

  Doctor _emptyDoctor() {
    return const Doctor(
      id: '',
      fullNameEn: '',
      fullNameAr: '',
      specialtyEn: '',
      specialtyAr: '',
      clinicEn: '',
      clinicAr: '',
      email: '',
      licenseId: '',
      code: '',
    );
  }

  // --------------------------------------------------------- initialization

  /// Loads only the platform-provided exercise library.
  ///
  /// This library is separate from patient plans.
  void _loadDefaultLibrary() {
    _library
      ..clear()
      ..addAll(SampleData.build().library);
  }

  void _clearAccountData() {
    _patients.clear();
    _requests.clear();
    _plans.clear();
    _sessions.clear();
    _doctorNotifications.clear();
    _patientNotifications.clear();

    _completedLibraryIds.clear();
    _points.clear();

    _patientPoints = 0;
    _painReported = false;
    _notificationSeq = 0;
  }

  /// Initializes the Store for the currently authenticated account.
  ///
  /// Call this after Firebase login or signup.
  Future<void> initializeForUser({
    required String uid,
    required Role role,
  }) async {
    _isLoading = true;
    _isDemo = false;

    _currentPatientId = uid;
    _role = role;
    _doctorId = null;

    _clearAccountData();
    _doctor = _emptyDoctor();

    // Keep the default library while clearing account-specific data.
    _loadDefaultLibrary();

    notifyListeners();

    try {
      if (role == Role.doctor) {
        await _loadDoctorData(uid);
      } else {
        await _loadPatientData(uid);
      }

      // DEBUG: Check account and loaded patients.
      debugPrint('========== ACCOUNT DEBUG ==========');
      debugPrint('UID: $uid');
      debugPrint('Role: $_role');
      debugPrint('Is Demo: $_isDemo');
      debugPrint('Patients: ${_patients.length}');
      debugPrint('Connected Patients: ${connectedPatients.length}');
      debugPrint('===================================');
    } catch (e, stackTrace) {
      debugPrint('KhotwaStore initialization error: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --------------------------------------------------------- patient loading


  Future<void> _loadPatientData(String uid) async {
    debugPrint('========== PATIENT LOGIN DEBUG ==========');
    debugPrint('Patient UID: $uid');

    final userDoc = await _firestore.collection('users').doc(uid).get();

    debugPrint('User document exists: ${userDoc.exists}');

    if (!userDoc.exists) {
      debugPrint('ERROR: Patient user document not found.');
      return;
    }

    final data = userDoc.data() ?? {};

    final patient = Patient(
      id: uid,
      nameEn: (data['name'] ?? '').toString(),
      nameAr: (data['nameAr'] ?? data['name'] ?? '').toString(),
      age: (data['age'] as num?)?.toInt() ?? 0,
      gender: Gender.values.firstWhere(
            (g) => g.name == data['gender'],
        orElse: () => Gender.male,
      ),
      diagnosisEn: (data['diagnosisEn'] ?? '').toString(),
      diagnosisAr: (data['diagnosisAr'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      phone: (data['phone'] ?? '').toString(),
    );

    _patients.add(patient);

    _doctorId = data['doctorUid']?.toString();

    debugPrint('Doctor UID from user document: $_doctorId');

    if (_doctorId == null || _doctorId!.isEmpty) {
      debugPrint('ERROR: Doctor UID is missing.');
      debugPrint('=========================================');
      return;
    }

    await _loadPatientDoctorData(_doctorId!, uid);

    final request = requestFor(uid);

    debugPrint('Request Found: ${request != null}');
    debugPrint('Request Status: ${request?.status}');
    debugPrint('Current Connection Status: $currentConnectionStatus');
    debugPrint('=========================================');
  }

  Future<void> _loadPatientDoctorData(
      String doctorUid,
      String patientUid,
      ) async {
    final doctorRef = _firestore.collection('doctors').doc(doctorUid);

    debugPrint('Loading doctor data...');
    debugPrint('Doctor UID: $doctorUid');
    debugPrint('Patient UID: $patientUid');

    // Doctor profile.
    final doctorDoc = await doctorRef.get();

    debugPrint('Doctor document exists: ${doctorDoc.exists}');

    if (doctorDoc.exists) {
      final data = doctorDoc.data() ?? {};

      _doctor = Doctor.fromMap({
        ...data,
        'id': data['id'] ?? doctorDoc.id,
      });
    }

    // Patient's connection request.
    final requestDoc =
    await doctorRef.collection('requests').doc(patientUid).get();

    debugPrint('Request document exists: ${requestDoc.exists}');

    if (requestDoc.exists) {
      final data = requestDoc.data() ?? {};

      debugPrint('Firestore request status: ${data['status']}');

      _requests.add(
        ConnectionRequest.fromMap({
          ...data,
          'id': data['id'] ?? requestDoc.id,
        }),
      );
    }

    // Patient's treatment plans.
    final plansQuery = await doctorRef
        .collection('plans')
        .where('patientId', isEqualTo: patientUid)
        .get();

    _plans.addAll(
      plansQuery.docs.map(
            (doc) => TreatmentPlan.fromMap({
          ...doc.data(),
          'id': doc.data()['id'] ?? doc.id,
        }),
      ),
    );

    debugPrint('Patient plans loaded: ${_plans.length}');

    // Patient's sessions.
    final sessionsQuery = await doctorRef
        .collection('sessions')
        .where('patientId', isEqualTo: patientUid)
        .get();

    _sessions.addAll(
      sessionsQuery.docs.map(
            (doc) => SessionLog.fromMap({
          ...doc.data(),
          'id': doc.data()['id'] ?? doc.id,
        }),
      ),
    );

    debugPrint('Patient sessions loaded: ${_sessions.length}');

    // Patient's notifications.
    final notificationsQuery = await doctorRef
        .collection('notifications')
        .where('patientId', isEqualTo: patientUid)
        .get();

    _patientNotifications.addAll(
      notificationsQuery.docs.map(
            (doc) => AppNotification.fromMap({
          ...doc.data(),
          'id': doc.data()['id'] ?? doc.id,
        }),
      ),
    );

    debugPrint(
      'Patient notifications loaded: ${_patientNotifications.length}',
    );
  }




  // ---------------------------------------------------------- doctor loading

  Future<void> _loadDoctorData(String uid) async {
    final doctorRef = _firestore.collection('doctors').doc(uid);

    // Doctor profile.
    final doctorDoc = await doctorRef.get();

    if (doctorDoc.exists) {
      final data = doctorDoc.data() ?? {};

      _doctor = Doctor.fromMap({
        ...data,
        'id': data['id'] ?? doctorDoc.id,
      });
    }

    _doctorId = uid;

    // Connection requests.
    final requestsQuery = await doctorRef
        .collection('requests')
        .orderBy('requestedAt', descending: true)
        .get();

    _requests.addAll(
      requestsQuery.docs.map(
            (doc) => ConnectionRequest.fromMap({
          ...doc.data(),
          'id': doc.data()['id'] ?? doc.id,
        }),
      ),
    );

    // Connected patients.
    // This subcollection is populated when the doctor accepts a request.
    final patientsQuery = await doctorRef.collection('patients').get();

    // DEBUG: Check Firestore patients documents.
    debugPrint('========== PATIENTS DEBUG ==========');
    debugPrint('Doctor UID: $uid');
    debugPrint('Firestore documents: ${patientsQuery.docs.length}');

    for (final doc in patientsQuery.docs) {
      final data = doc.data();

      _patients.add(
        Patient(
          id: data['patientUid']?.toString() ?? doc.id,
          nameEn: (data['patientName'] ?? '').toString(),
          nameAr: (data['patientNameAr'] ?? data['patientName'] ?? '')
              .toString(),
          age: (data['age'] as num?)?.toInt() ?? 0,
          gender: Gender.values.firstWhere(
                (g) => g.name == data['gender'],
            orElse: () => Gender.male,
          ),
          diagnosisEn: (data['diagnosisEn'] ?? '').toString(),
          diagnosisAr: (data['diagnosisAr'] ?? '').toString(),
          email: (data['patientEmail'] ?? '').toString(),
          phone: (data['phone'] ?? '').toString(),
        ),
      );
    }

    // DEBUG: Check how many patients were added to the Store.
    debugPrint('Loaded patients: ${_patients.length}');
    debugPrint('====================================');

    // Treatment plans.
    final plansQuery = await doctorRef.collection('plans').get();

    _plans.addAll(
      plansQuery.docs.map(
            (doc) => TreatmentPlan.fromMap({
          ...doc.data(),
          'id': doc.data()['id'] ?? doc.id,
        }),
      ),
    );

    // Sessions.
    final sessionsQuery = await doctorRef.collection('sessions').get();

    _sessions.addAll(
      sessionsQuery.docs.map(
            (doc) => SessionLog.fromMap({
          ...doc.data(),
          'id': doc.data()['id'] ?? doc.id,
        }),
      ),
    );

    // Doctor notifications.
    final notificationsQuery =
    await doctorRef.collection('notifications').get();

    _doctorNotifications.addAll(
      notificationsQuery.docs.map(
            (doc) => AppNotification.fromMap({
          ...doc.data(),
          'id': doc.data()['id'] ?? doc.id,
        }),
      ),
    );
  }

  /// Reloads the doctor's Firestore data.
  ///
  /// This is useful after accepting a patient request.
  Future<void> refreshDoctorData() async {
    final uid = _doctorId ?? _auth.currentUser?.uid;

    if (uid == null || uid.isEmpty || _role != Role.doctor) {
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      _patients.clear();
      _requests.clear();
      _plans.clear();
      _sessions.clear();
      _doctorNotifications.clear();

      await _loadDoctorData(uid);
    } catch (e, stackTrace) {
      debugPrint('KhotwaStore refresh error: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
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

  void configureDoctorAccount({
    required String uid,
    required String name,
    required String email,
    required String code,
  }) {
    _doctor = Doctor(
      id: uid,
      fullNameEn: name,
      fullNameAr: name,
      specialtyEn: 'Physiotherapist',
      specialtyAr: 'أخصائي علاج طبيعي',
      clinicEn: '',
      clinicAr: '',
      email: email,
      licenseId: '',
      code: code,
    );

    _currentPatientId = uid;
    _doctorId = uid;

    _clearAccountData();
    _loadDefaultLibrary();

    notifyListeners();
  }

  // -------------------------------------------------------------- patients

  List<Patient> get patients => List.unmodifiable(_patients);

  Patient get currentPatient {
    final patient = patientById(currentPatientId);

    if (patient != null) return patient;

    return Patient(
      id: currentPatientId,
      nameEn: '',
      nameAr: '',
      age: 0,
      gender: Gender.male,
      diagnosisEn: '',
      diagnosisAr: '',
    );
  }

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
        ..sort(
              (a, b) => (b.respondedAt ?? b.requestedAt)
              .compareTo(a.respondedAt ?? a.requestedAt),
        );

  List<ConnectionRequest> get rejectedRequests =>
      _requests.where((r) => r.isRejected).toList()
        ..sort(
              (a, b) => (b.respondedAt ?? b.requestedAt)
              .compareTo(a.respondedAt ?? a.requestedAt),
        );

  int get pendingRequestCount =>
      _requests.where((r) => r.isPending).length;

  ConnectionRequest? requestFor(String patientId) {
    for (final r in _requests) {
      if (r.patientId == patientId) return r;
    }

    return null;
  }

  ConnectionStatus? connectionStatusFor(String patientId) =>
      requestFor(patientId)?.status;

  /// In a real doctor account, the patients subcollection is the source
  /// of truth for connected patients.
  ///
  /// Demo and patient accounts keep the original request-based behavior.
  List<Patient> get connectedPatients {
    if (_role == Role.doctor && !_isDemo) {
      return List.unmodifiable(_patients);
    }

    return _requests
        .where((r) => r.isAccepted)
        .map((r) => patientById(r.patientId))
        .whereType<Patient>()
        .toList();
  }

  int get connectedPatientCount => connectedPatients.length;

  ConnectionStatus? get currentConnectionStatus =>
      connectionStatusFor(currentPatientId);

  String? get currentRejectionReason =>
      requestFor(currentPatientId)?.rejectionReason;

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

  int get completedSessionsThisWeek => _sessions
      .where((s) => s.isCompleted && s.date.isAfter(_weekStart))
      .length;

  DateTime get _weekStart =>
      DateTime(_now.year, _now.month, _now.day)
          .subtract(const Duration(days: 6));

  List<DailyCompletion> weeklyCompletion() {
    final start = _weekStart;

    return List.generate(7, (i) {
      final day = DateTime(start.year, start.month, start.day)
          .add(Duration(days: i));

      final daySessions = _sessions.where(
            (s) =>
        s.date.year == day.year &&
            s.date.month == day.month &&
            s.date.day == day.day,
      );

      return DailyCompletion(
        date: day,
        completed: daySessions.where((s) => s.isCompleted).length,
        missed: daySessions.where((s) => s.isMissed).length,
      );
    });
  }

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

    final total = list.fold<double>(
      0,
          (sum, p) => sum + adherenceFor(p.id),
    );

    return total / list.length;
  }

  double get averageCompletion {
    final list = connectedPatients
        .map((p) => planFor(p.id))
        .whereType<TreatmentPlan>()
        .toList();

    if (list.isEmpty) return 0;

    final total = list.fold<double>(
      0,
          (sum, p) => sum + p.completion,
    );

    return total / list.length;
  }

  double  completionFor(String patientId) =>
      planFor(patientId)?.completion ?? 0;

  double accuracyFor(String patientId, {int days = 7}) {
    final since = _now.subtract(Duration(days: days));

    final completed = sessionsFor(patientId)
        .where((s) => s.isCompleted && s.date.isAfter(since))
        .toList();

    if (completed.isEmpty) return 0;

    final total = completed.fold<double>(
      0,
          (sum, s) => sum + s.accuracy,
    );

    return total / completed.length;
  }

  int missedSessionsFor(String patientId, {int days = 7}) {
    final since = _now.subtract(Duration(days: days));

    return sessionsFor(patientId)
        .where((s) => s.isMissed && s.date.isAfter(since))
        .length;
  }

  List<AttentionReason> attentionReasonsFor(String patientId) {
    final weekAgo = _now.subtract(const Duration(days: 7));

    final recent = sessionsFor(patientId)
        .where((s) => s.date.isAfter(weekAgo))
        .toList();

    final missed = recent.where((s) => s.isMissed).length;
    final accuracy = accuracyFor(patientId);

    final pain =
        recent.any((s) => s.painReported) || _painReportedFor(patientId);

    return <AttentionReason>[
      if (missed >= 2) AttentionReason.missedSessions,
      if (accuracy > 0 && accuracy < 0.75)
        AttentionReason.lowAccuracy,
      if (pain) AttentionReason.painReport,
    ];
  }

  bool needsAttention(String patientId) =>
      attentionReasonsFor(patientId).isNotEmpty;

  List<PatientAttention> attentionList() {
    final result = <PatientAttention>[];

    for (final patient in connectedPatients) {
      final reasons = attentionReasonsFor(patient.id);

      if (reasons.isEmpty) continue;

      result.add(
        PatientAttention(
          patient: patient,
          plan: planFor(patient.id),
          reasons: reasons,
          missedSessions: missedSessionsFor(patient.id),
          accuracy: accuracyFor(patient.id),
          lastSessionAt: lastSessionFor(patient.id)?.date,
        ),
      );
    }

    result.sort((a, b) => b.reasons.length.compareTo(a.reasons.length));

    return result;
  }

  List<WeeklyProgress> weeklyProgressFor(
      String patientId, {
        int weeks = 6,
      }) {
    final today = DateTime(_now.year, _now.month, _now.day);

    final thisMonday =
    today.subtract(Duration(days: today.weekday - 1));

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
          : completed.fold<double>(
        0,
            (sum, s) => sum + s.accuracy,
      ) /
          completed.length;

      result.add(
        WeeklyProgress(
          weekStart: start,
          accuracy: accuracy,
          completed: completed.length,
          missed: week.where((s) => s.isMissed).length,
          interrupted:
          week.where((s) => s.status == SessionStatus.interrupted).length,
        ),
      );
    }

    return result;
  }

  Map<SessionStatus, int> sessionStatusCounts(String patientId) {
    final counts = <SessionStatus, int>{};

    for (final session in sessionsFor(patientId)) {
      counts.update(
        session.status,
            (value) => value + 1,
        ifAbsent: () => 1,
      );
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

  List<LevelApproval> get pendingLevelApprovals {
    final connected = connectedPatients.map((p) => p.id).toSet();
    final result = <LevelApproval>[];

    for (final plan in _plans) {
      if (!plan.awaitingLevelApproval) continue;
      if (!connected.contains(plan.patientId)) continue;

      final patient = patientById(plan.patientId);

      if (patient == null) continue;

      result.add(
        LevelApproval(
          patient: patient,
          plan: plan,
          levelIndex: plan.activeLevelIndex,
          requestedAt: plan.levelSubmittedAt ?? plan.updatedAt,
          accuracy: accuracyFor(plan.patientId),
        ),
      );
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

  bool isPlanPaused(String patientId) =>
      planFor(patientId)?.status == PlanStatus.paused;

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

    if (newTitleEn != null && newTitleEn.isNotEmpty) {
      plan.titleEn = newTitleEn;
    }

    if (newTitleAr != null && newTitleAr.isNotEmpty) {
      plan.titleAr = newTitleAr;
    }

    if (descriptionEn != null) {
      plan.descriptionEn = descriptionEn.trim();
    }

    if (descriptionAr != null) {
      plan.descriptionAr = descriptionAr.trim();
    }

    if (scheduleDays != null && scheduleDays.isNotEmpty) {
      plan.scheduleDays = Set<int>.from(scheduleDays);
    }

    if (progressionRule != null) {
      plan.progressionRule = progressionRule;
    }

    plan.updatedAt = _now;

    _notifyPlanUpdated(patientId);

    notifyListeners();
  }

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

    notifyListeners();
  }

  ConnectionRequest? _requestById(String id) {
    for (final r in _requests) {
      if (r.id == id) return r;
    }

    return null;
  }

  // ---------------------------------------------------- patient actions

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

    _requests.add(
      ConnectionRequest(
        id: 'req-$currentPatientId-${_now.millisecondsSinceEpoch}',
        patientId: currentPatientId,
        requestedAt: _now,
        noteEn: hasNote ? trimmed : patient.diagnosisEn,
        noteAr: hasNote ? trimmed : patient.diagnosisAr,
      ),
    );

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

  void cancelConnectionRequest() {
    final existing = requestFor(currentPatientId);

    if (existing == null || !existing.isPending) return;

    _requests.remove(existing);

    notifyListeners();
  }

  void completeExercise({
    required String libraryId,
    required int points,
    int? correctReps,
    int? incorrectReps,
  }) {
    final plan = currentPatientPlan;

    final isNew = _completedLibraryIds.add(libraryId);

    if (isNew) {
      _points.update(
        currentPatientId,
            (value) => value + points,
        ifAbsent: () => points,
      );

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
          bodyEn:
          'Level ${plan.levelNumber} unlocked automatically. Keep going!',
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

  void reportPain({
    String? note,
    int? correctReps,
    int? incorrectReps,
  }) {
    if (!_painReported) {
      _painReported = true;
    }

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
      bodyEn:
      '${_doctor.fullNameEn} has been notified about your discomfort.',
      bodyAr: 'تم إبلاغ ${_doctor.fullNameAr} بإحساسك بالألم.',
      targetTab: 0,
    );

    notifyListeners();
  }

  int pointsFor(String patientId) => _points[patientId] ?? 0;

  int get patientPoints =>
      _points[currentPatientId] ?? _patientPoints;

  bool get painReported => _painReported;

  Set<String> get completedLibraryIds =>
      Set.unmodifiable(_completedLibraryIds);

  bool isExerciseDone(String libraryId) =>
      _completedLibraryIds.contains(libraryId);

  bool get levelAwaitingApproval =>
      currentPatientPlan?.awaitingLevelApproval ?? false;

  double get currentPlanCompletion =>
      currentPatientPlan?.completion ?? 0;

  double get currentPatientAdherence =>
      adherenceFor(currentPatientId);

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

  // --------------------------------------------------------------- demo reset

  void resetDemo() {
    _load(SampleData.build());

    _role = Role.patient;
    _isDemo = true;
    _currentPatientId = SampleData.currentPatientId;
    _doctorId = null;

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

  // ---------------------------------------------------------- demo data loader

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
}
