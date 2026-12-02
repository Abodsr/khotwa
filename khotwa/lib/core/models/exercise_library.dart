enum BodyPart { knee, shoulder, lowerBack, hip, ankle }

extension BodyPartLabel on BodyPart {
  String get labelEn => switch (this) {
        BodyPart.knee => 'Knee',
        BodyPart.shoulder => 'Shoulder',
        BodyPart.lowerBack => 'Lower back',
        BodyPart.hip => 'Hip',
        BodyPart.ankle => 'Ankle',
      };

  String get labelAr => switch (this) {
        BodyPart.knee => 'الركبة',
        BodyPart.shoulder => 'الكتف',
        BodyPart.lowerBack => 'أسفل الظهر',
        BodyPart.hip => 'الحوض',
        BodyPart.ankle => 'الكاحل',
      };
}

/// Points are assigned by the system, never typed by the doctor.
class ExerciseScoring {
  const ExerciseScoring._();

  static const int pointsPerRep = 2;

  static int points({required int sets, required int reps}) =>
      sets * reps * pointsPerRep;
}

/// A platform-provided exercise. Every item ships with a built-in demo video
/// and written steps; there is no doctor video upload.
class LibraryExercise {
  const LibraryExercise({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.bodyPart,
    required this.focusEn,
    required this.focusAr,
    required this.defaultSets,
    required this.defaultReps,
    required this.stepsEn,
    required this.stepsAr,
    this.hasVideo = true,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final BodyPart bodyPart;
  final String focusEn;
  final String focusAr;
  final int defaultSets;
  final int defaultReps;
  final List<String> stepsEn;
  final List<String> stepsAr;

  /// Built-in demonstration video, not an uploaded asset.
  final bool hasVideo;

  int get defaultPoints =>
      ExerciseScoring.points(sets: defaultSets, reps: defaultReps);
}
