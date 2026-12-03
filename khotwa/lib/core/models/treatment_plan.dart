
import 'package:cloud_firestore/cloud_firestore.dart';
import 'exercise_library.dart';

enum ProgressionRule {
  /// The next level unlocks as soon as the patient finishes every exercise.
  automatic,

  /// The next level stays locked until the doctor approves.
  doctorApproval,
}

extension ProgressionRuleLabel on ProgressionRule {
  String get labelEn => switch (this) {
    ProgressionRule.automatic => 'Automatic unlocking',
    ProgressionRule.doctorApproval => 'Doctor approval required',
  };

  String get labelAr => switch (this) {
    ProgressionRule.automatic => 'فتح تلقائي',
    ProgressionRule.doctorApproval => 'موافقة الدكتور مطلوبة',
  };
}

enum PlanStatus { draft, active, paused, completed }

extension PlanStatusLabel on PlanStatus {
  String get labelEn => switch (this) {
    PlanStatus.draft => 'Draft',
    PlanStatus.active => 'Active',
    PlanStatus.paused => 'Paused',
    PlanStatus.completed => 'Completed',
  };

  String get labelAr => switch (this) {
    PlanStatus.draft => 'مسودة',
    PlanStatus.active => 'نشطة',
    PlanStatus.paused => 'متوقفة مؤقتًا',
    PlanStatus.completed => 'مكتملة',
  };
}

/// One exercise inside a level, with the doctor's prescription.
class PlanExercise {
  const PlanExercise({
    required this.id,
    required this.libraryId,
    required this.sets,
    required this.reps,
    required this.sequence,
  });

  final String id;
  final String libraryId;
  final int sets;
  final int reps;
  final int sequence;

  /// Read-only points the patient will earn for this exercise.
  int get points => ExerciseScoring.points(sets: sets, reps: reps);

  PlanExercise copyWith({
    int? sets,
    int? reps,
    int? sequence,
  }) =>
      PlanExercise(
        id: id,
        libraryId: libraryId,
        sets: sets ?? this.sets,
        reps: reps ?? this.reps,
        sequence: sequence ?? this.sequence,
      );

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'libraryId': libraryId,
      'sets': sets,
      'reps': reps,
      'sequence': sequence,
    };
  }

  factory PlanExercise.fromMap(Map<String, dynamic> map) {
    return PlanExercise(
      id: map['id'] as String,
      libraryId: map['libraryId'] as String,
      sets: (map['sets'] as num).toInt(),
      reps: (map['reps'] as num).toInt(),
      sequence: (map['sequence'] as num).toInt(),
    );
  }
}

class PlanLevel {
  const PlanLevel({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.exercises,
  });

  final String id;
  final String titleEn;
  final String titleAr;
  final List<PlanExercise> exercises;

  int get totalReps =>
      exercises.fold(0, (total , e) => total  + e.sets * e.reps);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'titleEn': titleEn,
      'titleAr': titleAr,
      'exercises': exercises.map((e) => e.toMap()).toList(),
    };
  }

  factory PlanLevel.fromMap(Map<String, dynamic> map) {
    return PlanLevel(
      id: map['id'] as String,
      titleEn: map['titleEn'] as String,
      titleAr: map['titleAr'] as String,
      exercises: (map['exercises'] as List<dynamic>? ?? [])
          .map(
            (e) => PlanExercise.fromMap(
          Map<String, dynamic>.from(e as Map),
        ),
      )
          .toList(),
    );
  }
}

/// A doctor-built treatment plan. Both experiences read the same instance.
///
/// Mutations happen only inside KhotwaStore; the mutable fields below exist
/// so the store can advance a plan without rebuilding the whole object graph.
class TreatmentPlan {
  TreatmentPlan({
    required this.id,
    required this.patientId,
    required this.titleEn,
    required this.titleAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.startDate,
    required this.scheduleDays,
    required this.progressionRule,
    required this.levels,
    this.status = PlanStatus.active,
    this.activeLevelIndex = 0,
    this.awaitingLevelApproval = false,
    this.levelSubmittedAt,
    DateTime? updatedAt,
    Set<String>? completedExerciseIds,
  })  : updatedAt = updatedAt ?? DateTime.now(),
        completedExerciseIds = completedExerciseIds ?? <String>{};

  final String id;
  final String patientId;

  /// Editable by the doctor from the patient profile.
  String titleEn;
  String titleAr;
  String descriptionEn;
  String descriptionAr;

  final DateTime startDate;

  /// Weekly session days, using DateTime.monday ... DateTime.sunday (1–7).
  Set<int> scheduleDays;

  ProgressionRule progressionRule;
  final List<PlanLevel> levels;

  PlanStatus status;
  int activeLevelIndex;

  /// True when the patient finished the active level and the doctor has to
  /// review it before the next one unlocks.
  bool awaitingLevelApproval;

  DateTime? levelSubmittedAt;
  DateTime updatedAt;

  /// IDs of the PlanExercises completed inside the active level.
  final Set<String> completedExerciseIds;

  PlanLevel get activeLevel =>
      levels[activeLevelIndex.clamp(0, levels.length - 1)];

  bool get isActive => status == PlanStatus.active;
  bool get isPaused => status == PlanStatus.paused;

  bool get hasNextLevel => activeLevelIndex < levels.length - 1;

  int get levelNumber => activeLevelIndex + 1;

  int get levelCount => levels.length;

  /// Progress through the whole plan, 0–1.
  double get completion {
    if (levels.isEmpty) return 0;

    final active = activeLevel;
    final doneInLevel = active.exercises
        .where((e) => completedExerciseIds.contains(e.id))
        .length;

    final levelFraction =
    active.exercises.isEmpty ? 0.0 : doneInLevel / active.exercises.length;

    final value = (activeLevelIndex + levelFraction) / levels.length;
    return value.clamp(0.0, 1.0);
  }

  /// True when every exercise of the active level is ticked off.
  bool get isActiveLevelComplete {
    final active = activeLevel;
    return active.exercises.isNotEmpty &&
        active.exercises.every((e) => completedExerciseIds.contains(e.id));
  }

  bool get isCurrentLevelFinished =>
      isActiveLevelComplete || awaitingLevelApproval;

  void markExerciseDone(String planExerciseId) {
    completedExerciseIds.add(planExerciseId);
    updatedAt = DateTime.now();
  }

  void unlockNextLevel() {
    if (!hasNextLevel) {
      status = PlanStatus.completed;
      awaitingLevelApproval = false;
      completedExerciseIds.clear();
      return;
    }

    activeLevelIndex += 1;
    awaitingLevelApproval = false;
    levelSubmittedAt = null;
    completedExerciseIds.clear();
    updatedAt = DateTime.now();
  }

  String scheduleLabelEn() => _scheduleLabel('en');
  String scheduleLabelAr() => _scheduleLabel('ar');

  String _scheduleLabel(String lang) {
    const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const ar = ['إثن', 'ثلا', 'أربع', 'خمي', 'جمع', 'سبت', 'أحد'];

    final days = lang == 'ar' ? ar : en;
    final ordered = scheduleDays.toList()..sort();

    return ordered.map((d) => days[d - 1]).join(', ');
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'titleEn': titleEn,
      'titleAr': titleAr,
      'descriptionEn': descriptionEn,
      'descriptionAr': descriptionAr,
      'startDate': Timestamp.fromDate(startDate),
      'scheduleDays': scheduleDays.toList(),
      'progressionRule': progressionRule.name,
      'levels': levels.map((level) => level.toMap()).toList(),
      'status': status.name,
      'activeLevelIndex': activeLevelIndex,
      'awaitingLevelApproval': awaitingLevelApproval,
      'levelSubmittedAt': levelSubmittedAt == null
          ? null
          : Timestamp.fromDate(levelSubmittedAt!),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'completedExerciseIds': completedExerciseIds.toList(),
    };
  }

  factory TreatmentPlan.fromMap(Map<String, dynamic> map) {
    return TreatmentPlan(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      titleEn: map['titleEn'] as String? ?? '',
      titleAr: map['titleAr'] as String? ?? '',
      descriptionEn: map['descriptionEn'] as String? ?? '',
      descriptionAr: map['descriptionAr'] as String? ?? '',
      startDate: (map['startDate'] as Timestamp).toDate(),
      scheduleDays: (map['scheduleDays'] as List<dynamic>? ?? [])
          .map((day) => (day as num).toInt())
          .toSet(),
      progressionRule: ProgressionRule.values.firstWhere(
            (rule) => rule.name == map['progressionRule'],
        orElse: () => ProgressionRule.automatic,
      ),
      levels: (map['levels'] as List<dynamic>? ?? [])
          .map(
            (level) => PlanLevel.fromMap(
          Map<String, dynamic>.from(level as Map),
        ),
      )
          .toList(),
      status: PlanStatus.values.firstWhere(
            (value) => value.name == map['status'],
        orElse: () => PlanStatus.active,
      ),
      activeLevelIndex:
      (map['activeLevelIndex'] as num?)?.toInt() ?? 0,
      awaitingLevelApproval:
      map['awaitingLevelApproval'] as bool? ?? false,
      levelSubmittedAt: map['levelSubmittedAt'] == null
          ? null
          : (map['levelSubmittedAt'] as Timestamp).toDate(),
      updatedAt: map['updatedAt'] == null
          ? DateTime.now()
          : (map['updatedAt'] as Timestamp).toDate(),
      completedExerciseIds:
      (map['completedExerciseIds'] as List<dynamic>? ?? [])
          .map((id) => id as String)
          .toSet(),
    );
  }
}
