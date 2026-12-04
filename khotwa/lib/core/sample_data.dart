import 'models/app_notification.dart';
import 'models/connection_request.dart';
import 'models/doctor.dart';
import 'models/exercise_library.dart';
import 'models/patient.dart';
import 'models/session_log.dart';
import 'models/treatment_plan.dart';

/// Everything the demo starts with. Built once by [KhotwaStore.demo] and again
/// by `resetDemo`, so a reset always restores the same story.
class SampleSeed {
  const SampleSeed({
    required this.doctor,
    required this.patients,
    required this.requests,
    required this.library,
    required this.plans,
    required this.sessions,
    required this.doctorNotifications,
    required this.patientNotifications,
    required this.patientPoints,
    required this.pointsByPatient,
    required this.completedLibraryIds,
  });

  final Doctor doctor;
  final List<Patient> patients;
  final List<ConnectionRequest> requests;
  final List<LibraryExercise> library;
  final List<TreatmentPlan> plans;
  final List<SessionLog> sessions;
  final List<AppNotification> doctorNotifications;
  final List<AppNotification> patientNotifications;
  final int patientPoints;

  /// Total points earned per patient, shown on the doctor's patient profile.
  final Map<String, int> pointsByPatient;
  final Set<String> completedLibraryIds;
}

/// Realistic demo data for the doctor experience and the patient it is
/// connected to. Ids are stable so screens, tests and the patient prototype
/// can reference the same records.
class SampleData {
  const SampleData._();

  /// The patient using the patient app in this build.
  static const String currentPatientId = 'p-ahmed';

  static const String doctorCode = 'KH-4092';

  static SampleSeed build({DateTime? now}) {
    final today = now ?? DateTime.now();
    const doctor = Doctor(
      id: 'doc-tarek',
      fullNameEn: 'Dr. Tarek El-Mansoury',
      fullNameAr: 'د. طارق المنصوري',
      specialtyEn: 'Orthopedic & Sports Physiotherapy',
      specialtyAr: 'العلاج الطبيعي للعظام والإصابات الرياضية',
      clinicEn: 'Cairo Sports Rehab Clinic',
      clinicAr: 'عيادة القاهرة للتأهيل الرياضي',
      email: 'tarek.elm@khotwa.demo',
      licenseId: 'EG-PT-88214',
      code: doctorCode,
    );

    final patients = _patients();
    final library = _library();
    final plans = _plans(today);
    final requests = _requests(today);
    final sessions = _sessions(today, plans);

    return SampleSeed(
      doctor: doctor,
      patients: patients,
      requests: requests,
      library: library,
      plans: plans,
      sessions: sessions,
      doctorNotifications: _doctorNotifications(today),
      patientNotifications: _patientNotifications(today),
      patientPoints: 450,
      pointsByPatient: const {
        currentPatientId: 450,
        'p-mona': 1180,
        'p-omar': 640,
        'p-salma': 1720,
        'p-youssef': 380,
        'p-nour': 520,
      },
      completedLibraryIds: {'ske', 'slr'},
    );
  }

  // ------------------------------------------------------------- patients
  static List<Patient> _patients() => const [
        Patient(
          id: currentPatientId,
          nameEn: 'Ahmed Hassan',
          nameAr: 'أحمد حسن',
          age: 27,
          gender: Gender.male,
          diagnosisEn: 'Post-ACL reconstruction (right knee)',
          diagnosisAr: 'بعد إعادة بناء الرباط الصليبي (الركبة اليمنى)',
          email: 'ahmed.hassan@demo.khotwa',
        ),
        Patient(
          id: 'p-mona',
          nameEn: 'Mona Adel',
          nameAr: 'منى عادل',
          age: 34,
          gender: Gender.female,
          diagnosisEn: 'Post-ACL reconstruction, week 6',
          diagnosisAr: 'بعد إعادة بناء الرباط الصليبي، الأسبوع 6',
        ),
        Patient(
          id: 'p-omar',
          nameEn: 'Omar Khaled',
          nameAr: 'عمر خالد',
          age: 41,
          gender: Gender.male,
          diagnosisEn: 'Rotator cuff repair (right shoulder)',
          diagnosisAr: 'إصلاح الكفة المدورة (الكتف الأيمن)',
        ),
        Patient(
          id: 'p-salma',
          nameEn: 'Salma Youssef',
          nameAr: 'سلمى يوسف',
          age: 29,
          gender: Gender.female,
          diagnosisEn: 'Chronic lower back pain',
          diagnosisAr: 'ألم مزمن في أسفل الظهر',
        ),
        Patient(
          id: 'p-youssef',
          nameEn: 'Youssef Ibrahim',
          nameAr: 'يوسف إبراهيم',
          age: 52,
          gender: Gender.male,
          diagnosisEn: 'Total knee replacement rehab',
          diagnosisAr: 'تأهيل بعد تغيير مفصل الركبة',
        ),
        Patient(
          id: 'p-nour',
          nameEn: 'Nour Hassan',
          nameAr: 'نور حسن',
          age: 23,
          gender: Gender.female,
          diagnosisEn: 'Lateral ankle sprain, grade II',
          diagnosisAr: 'التواء الكاحل الخارجي، درجة ثانية',
        ),
        Patient(
          id: 'p-mahmoud',
          nameEn: 'Mahmoud Fathy',
          nameAr: 'محمود فتحي',
          age: 38,
          gender: Gender.male,
          diagnosisEn: 'Lumbar disc herniation, post-injection',
          diagnosisAr: 'انزلاق غضروفي قطني بعد الحقن',
        ),
        Patient(
          id: 'p-hana',
          nameEn: 'Hana Samir',
          nameAr: 'هناء سمير',
          age: 26,
          gender: Gender.female,
          diagnosisEn: 'Post-op shoulder instability',
          diagnosisAr: 'عدم ثبات الكتف بعد الجراحة',
        ),
        Patient(
          id: 'p-karim',
          nameEn: 'Karim Nabil',
          nameAr: 'كريم نبيل',
          age: 45,
          gender: Gender.male,
          diagnosisEn: 'Cervical radiculopathy',
          diagnosisAr: 'التهاب جذور عنقية',
        ),
      ];

  // ------------------------------------------------------------- requests
  static List<ConnectionRequest> _requests(DateTime today) => [
        ConnectionRequest(
          id: 'req-mona',
          patientId: 'p-mona',
          requestedAt: today.subtract(const Duration(days: 44)),
          status: ConnectionStatus.accepted,
          noteEn: 'ACL reconstruction 6 weeks ago, cleared by my surgeon.',
          noteAr: 'إعادة بناء الرباط الصليبي من 6 أسابيع، والدكتور الجراح وافق.',
          respondedAt: today.subtract(const Duration(days: 43)),
        ),
        ConnectionRequest(
          id: 'req-omar',
          patientId: 'p-omar',
          requestedAt: today.subtract(const Duration(days: 31)),
          status: ConnectionStatus.accepted,
          noteEn: 'Rotator cuff repair, 4 weeks post-op.',
          noteAr: 'إصلاح الكفة المدورة، 4 أسابيع بعد العملية.',
          respondedAt: today.subtract(const Duration(days: 30)),
        ),
        ConnectionRequest(
          id: 'req-salma',
          patientId: 'p-salma',
          requestedAt: today.subtract(const Duration(days: 66)),
          status: ConnectionStatus.accepted,
          noteEn: 'Lower back pain for 8 months, desk job.',
          noteAr: 'ألم أسفل الظهر من 8 شهور، شغل مكتبي.',
          respondedAt: today.subtract(const Duration(days: 65)),
        ),
        ConnectionRequest(
          id: 'req-youssef',
          patientId: 'p-youssef',
          requestedAt: today.subtract(const Duration(days: 22)),
          status: ConnectionStatus.accepted,
          noteEn: 'Total knee replacement 5 weeks ago.',
          noteAr: 'تغيير مفصل الركبة من 5 أسابيع.',
          respondedAt: today.subtract(const Duration(days: 21)),
        ),
        ConnectionRequest(
          id: 'req-nour',
          patientId: 'p-nour',
          requestedAt: today.subtract(const Duration(days: 13)),
          status: ConnectionStatus.accepted,
          noteEn: 'Ankle sprain from volleyball, grade II.',
          noteAr: 'التواء كاحل من الكرة الطائرة، درجة ثانية.',
          respondedAt: today.subtract(const Duration(days: 12)),
        ),
        ConnectionRequest(
          id: 'req-mahmoud',
          patientId: 'p-mahmoud',
          requestedAt: today.subtract(const Duration(hours: 2)),
          noteEn:
              'Lower back pain after an L4-L5 injection. My surgeon cleared me for rehab.',
          noteAr:
              'ألم في أسفل الظهر بعد حقن بين الفقرتين الرابعة والخامسة. الجراح وافق على التأهيل.',
        ),
        ConnectionRequest(
          id: 'req-hana',
          patientId: 'p-hana',
          requestedAt: today.subtract(const Duration(hours: 26)),
          noteEn: 'Shoulder instability after labrum repair, 4 weeks post-op.',
          noteAr: 'عدم ثبات الكتف بعد إصلاح الشفة، 4 أسابيع بعد العملية.',
        ),
        ConnectionRequest(
          id: 'req-karim',
          patientId: 'p-karim',
          requestedAt: today.subtract(const Duration(days: 10)),
          status: ConnectionStatus.rejected,
          noteEn: 'Neck pain going down my left arm.',
          noteAr: 'ألم في الرقبة نازل في دراعي الشمال.',
          rejectionReason:
              'Needs a neurological assessment first — not a physiotherapy case yet.',
          respondedAt: today.subtract(const Duration(days: 9)),
        ),
      ];

  // -------------------------------------------------------------- library
  static List<LibraryExercise> _library() => const [
        LibraryExercise(
          id: 'squat',
          nameEn: 'Bodyweight Squat',
          nameAr: 'تمرين السكوات',
          bodyPart: BodyPart.knee,
          focusEn: 'Quadriceps, glutes & knee stability',
          focusAr: 'تقوية الفخذ والأرداف وثبات الركبة',
          defaultSets: 3,
          defaultReps: 10,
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
        LibraryExercise(
          id: 'ske',
          nameEn: 'Seated Knee Extension',
          nameAr: 'فرد الركبة من الجلوس',
          bodyPart: BodyPart.knee,
          focusEn: 'Quadriceps activation',
          focusAr: 'تنشيط عضلة الفخذ الأمامية',
          defaultSets: 3,
          defaultReps: 10,
          stepsEn: [
            'Sit upright on a sturdy chair with your back supported.',
            'Straighten the knee slowly until the leg is level.',
            'Hold for 2 seconds, then lower over 3 seconds.',
          ],
          stepsAr: [
            'اقعد مفرود الضهر على كرسي ثابت.',
            'افرد الركبة ببطء لحد ما الرجل تبقى مستقيمة.',
            'ثبّت ثانيتين وبعدين انزل في 3 ثواني.',
          ],
        ),
        LibraryExercise(
          id: 'slr',
          nameEn: 'Straight Leg Raises',
          nameAr: 'رفع الرجل مستقيمة',
          bodyPart: BodyPart.knee,
          focusEn: 'Hip and thigh strength',
          focusAr: 'قوة الفخذ والحوض',
          defaultSets: 3,
          defaultReps: 10,
          stepsEn: [
            'Lie on your back with one knee bent.',
            'Tighten the thigh of the straight leg and raise it.',
            'Lower slowly, keeping the lower back flat.',
          ],
          stepsAr: [
            'استلقِ على ضهرك وركبة واحدة مثنية.',
            'شدّ عضلة الفخذ للرجل المستقيمة وارفعها.',
            'انزل ببطء وخلي أسفل ضهرك ملزوق في الأرض.',
          ],
        ),
        LibraryExercise(
          id: 'ws',
          nameEn: 'Wall Sits',
          nameAr: 'الجلوس على الحيطة',
          bodyPart: BodyPart.knee,
          focusEn: 'Knee stability and endurance',
          focusAr: 'ثبات الركبة والتحمل',
          defaultSets: 3,
          defaultReps: 10,
          stepsEn: [
            'Stand with your back against a wall, feet shoulder-width apart.',
            'Slide down until the knees reach about 45 degrees.',
            'Keep the knees over the ankles, then slide back up.',
          ],
          stepsAr: [
            'قف وضهرك على الحيطة والقدمين بعرض الكتفين.',
            'انزل لحد ما الركبتين توصل 45 درجة.',
            'خلي الركبتين فوق الكاحلين واطلع تاني ببطء.',
          ],
        ),
        LibraryExercise(
          id: 'quad-sets',
          nameEn: 'Quad Sets',
          nameAr: 'تقوية عضلة الفخذ الثابتة',
          bodyPart: BodyPart.knee,
          focusEn: 'Isometric quad activation',
          focusAr: 'تنشيط الفخذ بدون حركة',
          defaultSets: 3,
          defaultReps: 10,
          stepsEn: [
            'Sit with the leg straight and a rolled towel under the knee.',
            'Press the knee down into the towel and hold 5 seconds.',
            'Relax slowly and repeat.',
          ],
          stepsAr: [
            'اقعد والرجل مفرودة وفوطة ملفوفة تحت الركبة.',
            'اضغط الركبة على الفوطة وثبّت 5 ثواني.',
            'ارتخي ببطء وكرر.',
          ],
        ),
        LibraryExercise(
          id: 'heel-slides',
          nameEn: 'Heel Slides',
          nameAr: 'انزلاق الكعب',
          bodyPart: BodyPart.knee,
          focusEn: 'Knee flexion range',
          focusAr: 'مدى ثني الركبة',
          defaultSets: 3,
          defaultReps: 12,
          stepsEn: [
            'Lie on your back with both legs straight.',
            'Slide the heel towards your buttock as far as comfortable.',
            'Hold 2 seconds, then slide back out.',
          ],
          stepsAr: [
            'استلقِ على ضهرك والرجلين مفرودتين.',
            'اسحب الكعب ناحية المؤخرة لحد اللي تقدر عليه.',
            'ثبّت ثانيتين وارجع افرد الرجل.',
          ],
        ),
        LibraryExercise(
          id: 'ankle-pumps',
          nameEn: 'Ankle Pumps',
          nameAr: 'تحريك الكاحل',
          bodyPart: BodyPart.knee,
          focusEn: 'Circulation and swelling',
          focusAr: 'الدورة الدموية والتورم',
          defaultSets: 3,
          defaultReps: 15,
          stepsEn: [
            'Sit or lie with the leg supported.',
            'Point the toes away, then pull them towards you.',
            'Keep the movement smooth and pain-free.',
          ],
          stepsAr: [
            'اقعد أو استلقِ والرجل مسنودة.',
            'مدّ الأصابع بعيد وبعدين اسحبهم ناحيتك.',
            'خلي الحركة سهلة ومن غير ألم.',
          ],
        ),
        LibraryExercise(
          id: 'step-ups',
          nameEn: 'Step-Ups',
          nameAr: 'الطلوع على درجة',
          bodyPart: BodyPart.knee,
          focusEn: 'Single-leg strength',
          focusAr: 'قوة الرجل الواحدة',
          defaultSets: 3,
          defaultReps: 8,
          stepsEn: [
            'Stand in front of a low step and hold a rail.',
            'Step up with the operated leg, then down with control.',
            'Keep the knee tracking over the toes.',
          ],
          stepsAr: [
            'قف قدام درجة واطية وامسك في حاجة ثابتة.',
            'اطلع بالرجل المعمولة وبعدين انزل بتحكم.',
            'خلي الركبة ماشية في اتجاه الأصابع.',
          ],
        ),
        LibraryExercise(
          id: 'single-leg-balance',
          nameEn: 'Single-Leg Balance',
          nameAr: 'التوازن على رجل واحدة',
          bodyPart: BodyPart.knee,
          focusEn: 'Proprioception',
          focusAr: 'الإحساس بالوضع',
          defaultSets: 3,
          defaultReps: 10,
          stepsEn: [
            'Stand near a wall and lift one foot off the floor.',
            'Hold for 10 seconds with a soft knee.',
            'Switch legs and repeat.',
          ],
          stepsAr: [
            'قف جنب الحيطة وارفع رجل عن الأرض.',
            'ثبّت 10 ثواني والركبة مش مقفولة.',
            'بدّل الرجل وكرر.',
          ],
        ),
        LibraryExercise(
          id: 'terminal-knee-extension',
          nameEn: 'Terminal Knee Extension',
          nameAr: 'فرد الركبة النهائي',
          bodyPart: BodyPart.knee,
          focusEn: 'End-range quad control',
          focusAr: 'تحكم الفخذ في آخر المدى',
          defaultSets: 3,
          defaultReps: 10,
          stepsEn: [
            'Loop a band behind the knee and anchor it in front.',
            'Straighten the knee against the band.',
            'Hold 2 seconds and return slowly.',
          ],
          stepsAr: [
            'لف المطاط ورا الركبة وثبته قدامك.',
            'افرد الركبة ضد مقاومة المطاط.',
            'ثبّت ثانيتين وارجع ببطء.',
          ],
        ),
        LibraryExercise(
          id: 'pendulum',
          nameEn: 'Pendulum Swings',
          nameAr: 'تمارين البندول',
          bodyPart: BodyPart.shoulder,
          focusEn: 'Gentle shoulder mobility',
          focusAr: 'حركة الكتف الخفيفة',
          defaultSets: 3,
          defaultReps: 10,
          stepsEn: [
            'Lean forward and let the arm hang down.',
            'Swing the arm in small circles.',
            'Let momentum do the work, keep the shoulder relaxed.',
          ],
          stepsAr: [
            'اتكئ لقدام وسيب الدراع يتدلى.',
            'حرّك الدراع دواير صغيرة.',
            'سيب الحركة طبيعية وخلي الكتف مرتاح.',
          ],
        ),
        LibraryExercise(
          id: 'scapular-retraction',
          nameEn: 'Scapular Retraction',
          nameAr: 'ضم لوح الكتف',
          bodyPart: BodyPart.shoulder,
          focusEn: 'Posture and scapular control',
          focusAr: 'الوضعية وتحكم لوح الكتف',
          defaultSets: 3,
          defaultReps: 12,
          stepsEn: [
            'Sit tall with the arms relaxed.',
            'Squeeze the shoulder blades together and down.',
            'Hold 3 seconds, then release.',
          ],
          stepsAr: [
            'اقعد مستقيم والدراعات مرتاحة.',
            'اضم لوحي الكتف لبعض ولتحت.',
            'ثبّت 3 ثواني وبعدين ارتخي.',
          ],
        ),
        LibraryExercise(
          id: 'external-rotation',
          nameEn: 'Band External Rotation',
          nameAr: 'دوران خارجي بالمطاط',
          bodyPart: BodyPart.shoulder,
          focusEn: 'Rotator cuff strength',
          focusAr: 'قوة الكفة المدورة',
          defaultSets: 3,
          defaultReps: 10,
          stepsEn: [
            'Anchor a band at elbow height and hold it with the elbow at 90 degrees.',
            'Rotate the forearm outwards, keeping the elbow pinned.',
            'Return slowly.',
          ],
          stepsAr: [
            'ثبّت المطاط في ارتفاع الكوع وامسكه والكوع 90 درجة.',
            'دوّر الساعد لبره والكوع ثابت.',
            'ارجع ببطء.',
          ],
        ),
        LibraryExercise(
          id: 'pelvic-tilt',
          nameEn: 'Pelvic Tilts',
          nameAr: 'إمالة الحوض',
          bodyPart: BodyPart.lowerBack,
          focusEn: 'Lumbar control',
          focusAr: 'تحكم أسفل الظهر',
          defaultSets: 3,
          defaultReps: 10,
          stepsEn: [
            'Lie on your back with the knees bent.',
            'Flatten the lower back into the floor.',
            'Hold 5 seconds and release.',
          ],
          stepsAr: [
            'استلقِ على ضهرك والركبتين مثنية.',
            'الصق أسفل ضهرك في الأرض.',
            'ثبّت 5 ثواني وارتخي.',
          ],
        ),
        LibraryExercise(
          id: 'bird-dog',
          nameEn: 'Bird-Dog',
          nameAr: 'تمرين الطائر',
          bodyPart: BodyPart.lowerBack,
          focusEn: 'Core stability',
          focusAr: 'ثبات الجذع',
          defaultSets: 3,
          defaultReps: 8,
          stepsEn: [
            'Start on hands and knees with a neutral spine.',
            'Reach one arm forward and the opposite leg back.',
            'Hold 3 seconds, switch sides.',
          ],
          stepsAr: [
            'ابدأ على إيديك وركبتيك والضهر مستقيم.',
            'مدّ دراع لقدام والرجل المعاكسة لورا.',
            'ثبّت 3 ثواني وبدّل.',
          ],
        ),
        LibraryExercise(
          id: 'cat-camel',
          nameEn: 'Cat-Camel',
          nameAr: 'القط والجمل',
          bodyPart: BodyPart.lowerBack,
          focusEn: 'Spine mobility',
          focusAr: 'مرونة العمود الفقري',
          defaultSets: 3,
          defaultReps: 10,
          stepsEn: [
            'Start on hands and knees.',
            'Round the back up, then let it sag down slowly.',
            'Move one vertebra at a time.',
          ],
          stepsAr: [
            'ابدأ على إيديك وركبتيك.',
            'قوّس الضهر لفوق وبعدين سيب لتحت ببطء.',
            'حرّك فقرة فقرة.',
          ],
        ),
        LibraryExercise(
          id: 'glute-bridge',
          nameEn: 'Glute Bridge',
          nameAr: 'جسر المؤخرة',
          bodyPart: BodyPart.hip,
          focusEn: 'Glute strength',
          focusAr: 'قوة عضلات المؤخرة',
          defaultSets: 3,
          defaultReps: 12,
          stepsEn: [
            'Lie on your back with the knees bent, feet flat.',
            'Lift the hips until the body forms a line.',
            'Hold 2 seconds and lower slowly.',
          ],
          stepsAr: [
            'استلقِ على ضهرك والركبتين مثنية والقدمين ثابتة.',
            'ارفع الحوض لحد ما الجسم يبقى خط مستقيم.',
            'ثبّت ثانيتين وانزل ببطء.',
          ],
        ),
        LibraryExercise(
          id: 'clamshell',
          nameEn: 'Clamshells',
          nameAr: 'تمرين الصدفة',
          bodyPart: BodyPart.hip,
          focusEn: 'Hip abductors',
          focusAr: 'عضلات الحوض الخارجية',
          defaultSets: 3,
          defaultReps: 12,
          stepsEn: [
            'Lie on your side with the knees bent and stacked.',
            'Open the top knee while keeping the feet together.',
            'Lower with control.',
          ],
          stepsAr: [
            'استلقِ على جنبك والركبتين مثنية فوق بعض.',
            'افتح الركبة اللي فوق والقدمين ملزوقة.',
            'انزل بتحكم.',
          ],
        ),
        LibraryExercise(
          id: 'ankle-alphabet',
          nameEn: 'Ankle Alphabet',
          nameAr: 'أبجدية الكاحل',
          bodyPart: BodyPart.ankle,
          focusEn: 'Ankle mobility',
          focusAr: 'مرونة الكاحل',
          defaultSets: 3,
          defaultReps: 10,
          stepsEn: [
            'Sit with the foot off the floor.',
            'Draw the alphabet in the air with the toes.',
            'Keep the knee still.',
          ],
          stepsAr: [
            'اقعد والقدم مش لامسة الأرض.',
            'ارسم الحروف في الهوا بأصابع رجلك.',
            'خلي الركبة ثابتة.',
          ],
        ),
        LibraryExercise(
          id: 'calf-raise',
          nameEn: 'Calf Raises',
          nameAr: 'رفع السمانة',
          bodyPart: BodyPart.ankle,
          focusEn: 'Calf strength',
          focusAr: 'قوة السمانة',
          defaultSets: 3,
          defaultReps: 15,
          stepsEn: [
            'Stand with the feet hip-width apart, holding a rail.',
            'Rise onto the toes slowly.',
            'Lower over 3 seconds.',
          ],
          stepsAr: [
            'قف والقدمين بعرض الحوض وامسك في حاجة ثابتة.',
            'اطلع على أطراف الأصابع ببطء.',
            'انزل في 3 ثواني.',
          ],
        ),
        LibraryExercise(
          id: 'single-leg-calf',
          nameEn: 'Single-Leg Calf Raise',
          nameAr: 'رفع السمانة على رجل واحدة',
          bodyPart: BodyPart.ankle,
          focusEn: 'Ankle stability',
          focusAr: 'ثبات الكاحل',
          defaultSets: 3,
          defaultReps: 10,
          stepsEn: [
            'Stand on one foot near a wall.',
            'Rise onto the toes and hold 1 second.',
            'Lower slowly and repeat.',
          ],
          stepsAr: [
            'قف على رجل واحدة جنب الحيطة.',
            'اطلع على أطراف الأصابع وثبّت ثانية.',
            'انزل ببطء وكرر.',
          ],
        ),
      ];

  // ---------------------------------------------------------------- plans
  static List<TreatmentPlan> _plans(DateTime today) {
    PlanLevel level(String planId, String suffix, String en, String ar,
            List<List<Object>> rows) =>
        PlanLevel(
          id: 'lvl-$planId-$suffix',
          titleEn: en,
          titleAr: ar,
          exercises: [
            for (var i = 0; i < rows.length; i++)
              PlanExercise(
                id: 'pe-$planId-${rows[i][0]}',
                libraryId: rows[i][0] as String,
                sets: rows[i][1] as int,
                reps: rows[i][2] as int,
                sequence: i + 1,
              ),
          ],
        );

    return [
      TreatmentPlan(
        id: 'plan-ahmed',
        patientId: currentPatientId,
        titleEn: 'Post-ACL Knee Rehabilitation',
        titleAr: 'تأهيل الركبة بعد الرباط الصليبي',
        descriptionEn:
            'Progressive knee rehab after ACL reconstruction, three levels from activation to return to sport.',
        descriptionAr:
            'تأهيل تدريجي للركبة بعد إعادة بناء الرباط الصليبي، ثلاث مستويات من التنشيط للعودة للرياضة.',
        startDate: today.subtract(const Duration(days: 18)),
        scheduleDays: const {DateTime.sunday, DateTime.tuesday, DateTime.thursday},
        progressionRule: ProgressionRule.doctorApproval,
        activeLevelIndex: 1,
        levels: [
          level('ahmed', 'l1', 'Mobility & Activation', 'الحركة والتنشيط', [
            ['quad-sets', 3, 10],
            ['heel-slides', 3, 12],
            ['ankle-pumps', 3, 15],
          ]),
          level('ahmed', 'l2', 'Strength & Stability', 'القوة والثبات', [
            ['squat', 3, 10],
            ['ske', 3, 10],
            ['slr', 3, 10],
            ['ws', 3, 10],
          ]),
          level('ahmed', 'l3', 'Return to Sport', 'العودة للرياضة', [
            ['step-ups', 3, 8],
            ['single-leg-balance', 3, 10],
            ['terminal-knee-extension', 3, 10],
          ]),
        ],
        completedExerciseIds: {'pe-ahmed-ske', 'pe-ahmed-slr', 'pe-ahmed-ws'},
      ),
      TreatmentPlan(
        id: 'plan-mona',
        patientId: 'p-mona',
        titleEn: 'Post-ACL Knee Rehabilitation',
        titleAr: 'تأهيل الركبة بعد الرباط الصليبي',
        descriptionEn: 'Week 6 progression, strength and single-leg control.',
        descriptionAr: 'تقدم الأسبوع 6، قوة وتحكم على رجل واحدة.',
        startDate: today.subtract(const Duration(days: 44)),
        scheduleDays: const {DateTime.monday, DateTime.wednesday, DateTime.friday},
        progressionRule: ProgressionRule.doctorApproval,
        activeLevelIndex: 1,
        awaitingLevelApproval: true,
        levelSubmittedAt: today.subtract(const Duration(hours: 5)),
        levels: [
          level('mona', 'l1', 'Mobility & Activation', 'الحركة والتنشيط', [
            ['quad-sets', 3, 10],
            ['heel-slides', 3, 12],
          ]),
          level('mona', 'l2', 'Strength & Stability', 'القوة والثبات', [
            ['ske', 3, 12],
            ['slr', 3, 12],
            ['ws', 3, 10],
          ]),
          level('mona', 'l3', 'Return to Sport', 'العودة للرياضة', [
            ['step-ups', 3, 10],
            ['single-leg-balance', 3, 12],
          ]),
        ],
        completedExerciseIds: {'pe-mona-ske', 'pe-mona-slr', 'pe-mona-ws'},
      ),
      TreatmentPlan(
        id: 'plan-omar',
        patientId: 'p-omar',
        titleEn: 'Rotator Cuff Repair Protocol',
        titleAr: 'بروتوكول تأهيل الكفة المدورة',
        descriptionEn: 'Protected mobility first, then cuff strengthening.',
        descriptionAr: 'حركة محمية الأول، وبعدين تقوية الكفة.',
        startDate: today.subtract(const Duration(days: 30)),
        scheduleDays: const {DateTime.monday, DateTime.thursday, DateTime.saturday},
        progressionRule: ProgressionRule.automatic,
        levels: [
          level('omar', 'l1', 'Protected Mobility', 'حركة محمية', [
            ['pendulum', 3, 10],
            ['scapular-retraction', 3, 12],
          ]),
          level('omar', 'l2', 'Cuff Strengthening', 'تقوية الكفة', [
            ['external-rotation', 3, 10],
            ['scapular-retraction', 3, 15],
          ]),
        ],
        completedExerciseIds: {'pe-omar-pendulum'},
      ),
      TreatmentPlan(
        id: 'plan-salma',
        patientId: 'p-salma',
        titleEn: 'Lower Back Pain Management',
        titleAr: 'التعامل مع ألم أسفل الظهر',
        descriptionEn: 'Mobility, core control and lifting mechanics.',
        descriptionAr: 'مرونة وتحكم في الجذع وميكانيكا الرفع.',
        startDate: today.subtract(const Duration(days: 65)),
        scheduleDays: const {DateTime.tuesday, DateTime.friday, DateTime.sunday},
        progressionRule: ProgressionRule.automatic,
        activeLevelIndex: 2,
        levels: [
          level('salma', 'l1', 'Pain Relief', 'تخفيف الألم', [
            ['pelvic-tilt', 3, 10],
            ['cat-camel', 3, 10],
          ]),
          level('salma', 'l2', 'Core Control', 'تحكم الجذع', [
            ['bird-dog', 3, 8],
            ['glute-bridge', 3, 12],
          ]),
          level('salma', 'l3', 'Return to Loading', 'العودة للتحميل', [
            ['cat-camel', 3, 12],
            ['bird-dog', 3, 10],
            ['glute-bridge', 3, 15],
          ]),
        ],
        completedExerciseIds: {'pe-salma-cat-camel', 'pe-salma-bird-dog'},
      ),
      TreatmentPlan(
        id: 'plan-youssef',
        patientId: 'p-youssef',
        titleEn: 'TKR Rehabilitation',
        titleAr: 'تأهيل بعد تغيير مفصل الركبة',
        descriptionEn: 'Range of motion first, then closed-chain strength.',
        descriptionAr: 'مدى الحركة الأول، وبعدين قوة بالحركة.',
        startDate: today.subtract(const Duration(days: 21)),
        scheduleDays: const {DateTime.monday, DateTime.wednesday, DateTime.friday},
        progressionRule: ProgressionRule.doctorApproval,
        awaitingLevelApproval: true,
        levelSubmittedAt: today.subtract(const Duration(days: 1)),
        levels: [
          level('youssef', 'l1', 'Range of Motion', 'مدى الحركة', [
            ['ankle-pumps', 3, 15],
            ['heel-slides', 3, 12],
            ['quad-sets', 3, 10],
          ]),
          level('youssef', 'l2', 'Closed-Chain Strength', 'قوة بالحركة', [
            ['quad-sets', 3, 12],
            ['terminal-knee-extension', 3, 10],
            ['step-ups', 3, 8],
          ]),
        ],
        completedExerciseIds: {
          'pe-youssef-ankle-pumps',
          'pe-youssef-heel-slides',
          'pe-youssef-quad-sets',
        },
      ),
      TreatmentPlan(
        id: 'plan-nour',
        patientId: 'p-nour',
        titleEn: 'Ankle Sprain Recovery',
        titleAr: 'التعافي من التواء الكاحل',
        descriptionEn: 'Mobility, calf strength and balance retraining.',
        descriptionAr: 'مرونة وقوة سمانة وتدريب توازن.',
        startDate: today.subtract(const Duration(days: 12)),
        scheduleDays: const {DateTime.tuesday, DateTime.thursday, DateTime.saturday},
        progressionRule: ProgressionRule.automatic,
        levels: [
          level('nour', 'l1', 'Mobility & Activation', 'الحركة والتنشيط', [
            ['ankle-alphabet', 3, 10],
            ['calf-raise', 3, 15],
          ]),
          level('nour', 'l2', 'Balance & Control', 'التوازن والتحكم', [
            ['single-leg-calf', 3, 10],
            ['single-leg-balance', 3, 10],
          ]),
        ],
        completedExerciseIds: {'pe-nour-ankle-alphabet'},
      ),
    ];
  }

  // ------------------------------------------------------------- sessions
  static List<SessionLog> _sessions(
      DateTime today, List<TreatmentPlan> plans) {
    const reliability = {
      currentPatientId: 0.86,
      'p-mona': 0.90,
      'p-omar': 0.62,
      'p-salma': 0.94,
      'p-youssef': 0.55,
      'p-nour': 0.80,
    };
    const accuracy = {
      currentPatientId: 0.82,
      'p-mona': 0.88,
      'p-omar': 0.71,
      'p-salma': 0.93,
      'p-youssef': 0.66,
      'p-nour': 0.84,
    };

    final logs = <SessionLog>[];
    final midnight = DateTime(today.year, today.month, today.day);
    var patientIndex = 0;

    for (final plan in plans) {
      final reliabilityFor = reliability[plan.patientId];
      if (reliabilityFor == null) continue;
      final accuracyFor = accuracy[plan.patientId]!;
      patientIndex += 1;

      for (var daysAgo = 20; daysAgo >= 0; daysAgo--) {
        final date = midnight.subtract(Duration(days: daysAgo));
        if (!plan.scheduleDays.contains(date.weekday)) continue;

        final roll = ((daysAgo * 37 + patientIndex * 53) % 100) / 100.0;
        SessionStatus status;
        if (roll < reliabilityFor) {
          status = SessionStatus.completed;
        } else if (roll < reliabilityFor + 0.12) {
          status = SessionStatus.interrupted;
        } else {
          status = SessionStatus.missed;
        }

        final totalReps = 20 + ((daysAgo * 13 + patientIndex * 7) % 16);
        final correct =
            status == SessionStatus.missed ? 0 : (totalReps * accuracyFor).round();
        final incorrect = status == SessionStatus.missed
            ? 0
            : (totalReps - correct).clamp(0, totalReps);
        final hasPain = plan.patientId == 'p-youssef' &&
            (daysAgo == 2 || daysAgo == 9) &&
            status != SessionStatus.missed;

        logs.add(SessionLog(
          id: 'sess-${plan.patientId}-$daysAgo',
          patientId: plan.patientId,
          date: date,
          status: status,
          correctReps: correct,
          incorrectReps: incorrect,
          levelIndex: plan.activeLevelIndex,
          painReported: hasPain,
          painNote: hasPain ? 'Sharp pain at the front of the knee on the last reps.' : null,
        ));
      }
    }

    logs.sort((a, b) => b.date.compareTo(a.date));
    return logs;
  }

  // -------------------------------------------------------- notifications
  static List<AppNotification> _doctorNotifications(DateTime today) => [
        AppNotification(
          id: 'dn-1',
          titleEn: 'New connection request',
          titleAr: 'طلب اتصال جديد',
          bodyEn: 'Mahmoud Fathy, 38, asked to connect with code $doctorCode.',
          bodyAr: 'محمود فتحي، 38 سنة، طلب الاتصال بكود $doctorCode.',
          time: relativeTimeLabel(today.subtract(const Duration(hours: 2)), now: today),
          createdAt: today.subtract(const Duration(hours: 2)),
          kind: NotificationKind.connectionRequest,
          patientId: 'p-mahmoud',
        ),
        AppNotification(
          id: 'dn-2',
          titleEn: 'Level approval required',
          titleAr: 'مطلوب اعتماد مستوى',
          bodyEn: 'Mona Adel finished Level 2 and is waiting for your review.',
          bodyAr: 'منى عادل خلصت المستوى 2 ومستنية مراجعتك.',
          time: relativeTimeLabel(today.subtract(const Duration(hours: 5)), now: today),
          createdAt: today.subtract(const Duration(hours: 5)),
          kind: NotificationKind.levelApproval,
          patientId: 'p-mona',
        ),
        AppNotification(
          id: 'dn-3',
          titleEn: 'Pain reported',
          titleAr: 'تم تسجيل ألم',
          bodyEn: 'Youssef Ibrahim reported knee pain during his last session.',
          bodyAr: 'يوسف إبراهيم سجّل ألم في الركبة أثناء آخر جلسة.',
          time: relativeTimeLabel(today.subtract(const Duration(days: 1)), now: today),
          createdAt: today.subtract(const Duration(days: 1)),
          kind: NotificationKind.painAlert,
          patientId: 'p-youssef',
        ),
        AppNotification(
          id: 'dn-4',
          titleEn: 'Missed sessions',
          titleAr: 'جلسات فائتة',
          bodyEn: 'Omar Khaled missed 3 sessions this week.',
          bodyAr: 'عمر خالد فوّت 3 جلسات الأسبوع ده.',
          time: relativeTimeLabel(today.subtract(const Duration(days: 1)), now: today),
          createdAt: today.subtract(const Duration(days: 1)),
          kind: NotificationKind.sessionMissed,
          patientId: 'p-omar',
          read: true,
        ),
      ];

  static List<AppNotification> _patientNotifications(DateTime today) => [
        AppNotification(
          id: 'pn-1',
          titleEn: 'New Treatment Plan Published',
          titleAr: 'تم نشر خطة علاج جديدة',
          bodyEn: 'Dr. Tarek published Week 3 - Lower Limb Stability.',
          bodyAr: 'د. طارق نشر الأسبوع 3 - ثبات الطرف السفلي.',
          time: '2m',
          createdAt: today.subtract(const Duration(minutes: 2)),
          kind: NotificationKind.planPublished,
          targetTab: 1,
        ),
        AppNotification(
          id: 'pn-2',
          titleEn: 'Session reminder',
          titleAr: 'تذكير بالجلسة',
          bodyEn: 'Your session is ready. 1 exercise left today.',
          bodyAr: 'جلستك جاهزة. باقي تمرين واحد النهاردة.',
          time: '1h',
          createdAt: today.subtract(const Duration(hours: 1)),
          kind: NotificationKind.reminder,
          targetTab: 0,
        ),
        AppNotification(
          id: 'pn-3',
          titleEn: 'Great progress!',
          titleAr: 'تقدم رائع!',
          bodyEn: 'Your accuracy improved to 92% this week.',
          bodyAr: 'دقتك زادت لـ 92% الأسبوع ده.',
          time: 'Yesterday',
          createdAt: today.subtract(const Duration(days: 1)),
          kind: NotificationKind.progress,
          targetTab: 3,
          read: true,
        ),
      ];
}
