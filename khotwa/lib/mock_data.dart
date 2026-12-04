import 'package:flutter/material.dart';

import 'core/khotwa_store.dart';
import 'core/models/app_notification.dart';
import 'core/models/connection_request.dart';
import 'core/models/patient.dart';
import 'core/models/treatment_plan.dart';

export 'core/models/app_notification.dart';

enum AppStage { splash, onboarding, auth, doctor, pending, home }

class Exercise {
  final String id, nameEn, nameAr, focusEn, focusAr;
  final int sets, reps, points;
  final List<String> stepsEn, stepsAr;
  const Exercise({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.focusEn,
    required this.focusAr,
    required this.sets,
    required this.reps,
    required this.points,
    required this.stepsEn,
    required this.stepsAr,
  });
}

class MockData {
  static const patientName = 'Ahmed Hassan';
  static const patientNameAr = 'أحمد حسن';
  static const patientFirst = 'Ahmed';
  static const patientFirstAr = 'أحمد';
  static const doctorCode = 'KH-4092';
  static const doctorName = 'Dr. Tarek El-Mansoury';
  static const doctorNameAr = 'د. طارق المنصوري';
  static const doctorSpecEn = 'Orthopedic & Sports Physiotherapy';
  static const doctorSpecAr = 'العلاج الطبيعي للعظام والإصابات الرياضية';

  static const level1 = [
    ['Quad Sets', 'تقوية عضلة الفخذ الأمامية', '3 x 10'],
    ['Heel Slides', 'انزلاق الكعب', '3 x 12'],
    ['Ankle Pumps', 'تحريك الكاحل', '3 x 15'],
  ];

  /// The three exercises of the patient's active level. Ids match the exercise
  /// library so the shared store can tick the same exercise off for the doctor.
  static const exercises = <Exercise>[
    Exercise(
      id: 'squat',
      nameEn: 'Bodyweight Squat',
      nameAr: 'تمرين السكوات',
      focusEn: 'Quadriceps, glutes & knee stability',
      focusAr: 'تقوية الفخذ والأرداف وثبات الركبة',
      sets: 3,
      reps: 10,
      points: 50,
      stepsEn: [
        'Stand straight with feet shoulder-width apart and chest up.',
        'Lower your hips until your knees reach 90 degrees or below.',
        'Keep your back straight and avoid leaning too far forward.',
        'Push through your heels to return to standing.',
      ],
      stepsAr: [
        'قف مستقيماً مع فتح القدمين بعرض الكتفين.',
        'انزل بالحوض لحد ما توصل زاوية الركبة 90 درجة أو أقل.',
        'حافظ على استقامة ضهرك ومتميلش لقدام زيادة.',
        'ادفع بكعب رجلك وارجع للوقوف.',
      ],
    ),
    Exercise(
      id: 'ske',
      nameEn: 'Seated Knee Extension',
      nameAr: 'فرد الركبة من الجلوس',
      focusEn: 'Quadriceps activation',
      focusAr: 'تنشيط عضلة الفخذ الأمامية',
      sets: 3,
      reps: 10,
      points: 50,
      stepsEn: [
        'Sit upright on a sturdy chair with your back supported.',
        'Slowly straighten your knee until your leg is level.',
        'Hold for 2 seconds and squeeze your thigh.',
        'Lower slowly over 3 seconds. Do not drop the leg.',
      ],
      stepsAr: [
        'اقعد مفرود الضهر على كرسي ثابت.',
        'افرد الركبة ببطء لحد ما رجلك تبقى مستقيمة.',
        'ثبّت ثانيتين وشدّ عضلة الفخذ.',
        'انزل ببطء في 3 ثواني من غير ما ترمي رجلك.',
      ],
    ),
    Exercise(
      id: 'slr',
      nameEn: 'Straight Leg Raises',
      nameAr: 'رفع الرجل مستقيمة',
      focusEn: 'Hip and thigh strength',
      focusAr: 'قوة الفخذ والحوض',
      sets: 3,
      reps: 10,
      points: 50,
      stepsEn: [
        'Lie on your back, one knee bent, the other leg straight.',
        'Tighten the thigh of the straight leg.',
        'Raise it to the height of the bent knee.',
        'Lower slowly and keep your lower back flat.',
      ],
      stepsAr: [
        'استلقِ على ضهرك، ركبة مثنية والرجل التانية مستقيمة.',
        'شدّ عضلة فخذ الرجل المستقيمة.',
        'ارفعها لحد ارتفاع الركبة المثنية.',
        'انزل ببطء وخلي أسفل ضهرك ملزوق في الأرض.',
      ],
    ),
    Exercise(
      id: 'ws',
      nameEn: 'Wall Sits',
      nameAr: 'الجلوس على الحيطة',
      focusEn: 'Knee stability and endurance',
      focusAr: 'ثبات الركبة والتحمل',
      sets: 3,
      reps: 10,
      points: 50,
      stepsEn: [
        'Stand with your back against a wall, feet shoulder-width apart.',
        'Slide down until your knees reach about 45 degrees.',
        'Keep your knees over your ankles, not past your toes.',
        'Hold, then slide back up slowly.',
      ],
      stepsAr: [
        'قف وضهرك على الحيطة والقدمين بعرض الكتفين.',
        'انزل لحد ما الركبتين توصل حوالي 45 درجة.',
        'خلي الركبتين فوق الكاحلين مش قدام الأصابع.',
        'ثبّت، وبعدين اطلع ببطء.',
      ],
    ),
  ];

  static const weeklyActivity = [12.0, 18.0, 15.0, 22.0, 20.0, 10.0, 15.0];
  static const weeklyAccuracy = [72.0, 78.0, 81.0, 79.0, 86.0, 90.0, 92.0];
  static const daysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const daysAr = ['إثن', 'ثلا', 'أربع', 'خمي', 'جمع', 'سبت', 'أحد'];
}

/// UI state for the patient experience, plus a thin façade over the shared
/// [KhotwaStore].
///
/// The patient prototype screens were written against this class, so it keeps
/// their names (`points`, `done`, `progress`, `notifications`, …) while the
/// real data now lives in the one store the doctor side also reads. Every store
/// change is forwarded, so a doctor action rebuilds the patient widgets.
class AppState extends ChangeNotifier {
  AppState({required this.store}) {
    store.addListener(_syncFromStore);
  }

  final KhotwaStore store;

  bool isAr = false;
  AppStage stage = AppStage.splash;
  int tab = 0;
  bool reminderOn = true;
  TimeOfDay reminderTime = const TimeOfDay(hour: 18, minute: 0);

  void _syncFromStore() => notifyListeners();

  @override
  void dispose() {
    store.removeListener(_syncFromStore);
    super.dispose();
  }

  String tr(String en, String ar) => isAr ? ar : en;

  // ------------------------------------------------- patient data (shared)

  Patient get patient => store.currentPatient;

  int get points => store.patientPoints;

  Set<String> get done => store.completedLibraryIds;

  int get doneCount => done.length;

  bool get levelSubmitted => store.levelAwaitingApproval;

  bool get painReported => store.painReported;

  int get adherence => (store.currentPatientAdherence * 100).round();

  double get progress => store.currentPlanCompletion;

  bool get connectionRequested =>
      store.currentConnectionStatus != null &&
      store.currentConnectionStatus != ConnectionStatus.rejected;

  List<AppNotification> get notifications => store.patientNotifications;

  int get unread => store.unreadPatientNotifications;

  Exercise? exerciseForPlanItem(PlanExercise item) {
    for (final e in MockData.exercises) {
      if (e.id == item.libraryId) return e;
    }
    final lib = store.libraryExercise(item.libraryId);
    if (lib == null) return null;
    return Exercise(
      id: lib.id,
      nameEn: lib.nameEn,
      nameAr: lib.nameAr,
      focusEn: lib.focusEn,
      focusAr: lib.focusAr,
      sets: item.sets,
      reps: item.reps,
      points: item.points,
      stepsEn: lib.stepsEn,
      stepsAr: lib.stepsAr,
    );
  }

  List<Exercise> get activeExercises {
    final plan = store.currentPatientPlan;
    if (plan == null) return MockData.exercises;
    final list = <Exercise>[];
    for (final item in plan.activeLevel.exercises) {
      final ex = exerciseForPlanItem(item);
      if (ex != null) list.add(ex);
    }
    return list.isEmpty ? MockData.exercises : list;
  }

  int get activeDoneCount {
    final plan = store.currentPatientPlan;
    if (plan == null) return doneCount;
    return plan.activeLevel.exercises
        .where((e) => plan.completedExerciseIds.contains(e.id))
        .length;
  }

  int get activeTotalCount {
    final plan = store.currentPatientPlan;
    if (plan == null) return MockData.exercises.length;
    return plan.activeLevel.exercises.length;
  }

  Exercise? get nextExercise {
    final plan = store.currentPatientPlan;
    if (plan != null) {
      for (final item in plan.activeLevel.exercises) {
        if (!plan.completedExerciseIds.contains(item.id)) {
          final ex = exerciseForPlanItem(item);
          if (ex != null) return ex;
        }
      }
      return null;
    }
    for (final e in MockData.exercises) {
      if (!done.contains(e.id)) return e;
    }
    return null;
  }

  void toggleLang() {
    isAr = !isAr;
    notifyListeners();
  }

  void setLang(bool ar) {
    isAr = ar;
    notifyListeners();
  }

  void setStage(AppStage s) {
    stage = s;
    notifyListeners();
  }

  void setTab(int t) {
    tab = t;
    notifyListeners();
  }

  /// Sends the connection request to the doctor whose code the patient typed.
  Future<ConnectionRequestResult> requestConnection({
    String? code,
    String? note,
  }) async {
    final result = store.sendConnectionRequest(
      code: code ?? store.doctor.code,
      note: note,
    );
    if (result == ConnectionRequestResult.sent ||
        result == ConnectionRequestResult.alreadyPending) {
      stage = AppStage.pending;
    }
    notifyListeners();
    return result;
  }

  void markRead(AppNotification n) => store.markPatientNotificationRead(n.id);

  void markAllRead() => store.markAllPatientNotificationsRead();

  void setReminder(bool v) {
    reminderOn = v;
    notifyListeners();
  }

  void setReminderTime(TimeOfDay t) {
    reminderTime = t;
    notifyListeners();
  }

  /// Returns true when this exercise was newly completed (points awarded).
  bool completeExercise(
    Exercise e, {
    int? correctReps,
    int? incorrectReps,
  }) {
    final wasDone = store.isExerciseDone(e.id);
    store.completeExercise(
      libraryId: e.id,
      points: e.points,
      correctReps: correctReps,
      incorrectReps: incorrectReps,
    );
    return !wasDone;
  }

  void reportPain({int? correctReps, int? incorrectReps}) => store.reportPain(
        correctReps: correctReps,
        incorrectReps: incorrectReps,
      );

  void resetDemo() {
    store.resetDemo();
    tab = 0;
    stage = AppStage.onboarding;
    notifyListeners();
  }
}
