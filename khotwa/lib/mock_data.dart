import 'package:flutter/material.dart';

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

class AppNotification {
  final String titleEn, titleAr, bodyEn, bodyAr, time;
  bool read;
  final int targetTab; // tab to open when tapped
  AppNotification({
    required this.titleEn,
    required this.titleAr,
    required this.bodyEn,
    required this.bodyAr,
    required this.time,
    this.read = false,
    this.targetTab = 1,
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

  static const exercises = <Exercise>[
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

class AppState extends ChangeNotifier {
  bool isAr = false;
  AppStage stage = AppStage.splash;
  int tab = 0;
  bool connectionRequested = false;
  bool reminderOn = true;
  TimeOfDay reminderTime = const TimeOfDay(hour: 18, minute: 0);
  int points = 450;
  bool levelSubmitted = false;
  bool painReported = false;
  Set<String> done = {'ske', 'slr'};
  late List<AppNotification> notifications = _initialNotifications();

  String tr(String en, String ar) => isAr ? ar : en;

  List<AppNotification> _initialNotifications() => [
        AppNotification(
          titleEn: 'New Treatment Plan Published',
          titleAr: 'تم نشر خطة علاج جديدة',
          bodyEn: 'Dr. Tarek published Week 3 - Lower Limb Stability.',
          bodyAr: 'د. طارق نشر خطة الأسبوع 3 - ثبات الطرف السفلي.',
          time: '2m',
          targetTab: 1,
        ),
        AppNotification(
          titleEn: 'Session reminder',
          titleAr: 'تذكير بالجلسة',
          bodyEn: 'Your session is ready. 1 exercise left today.',
          bodyAr: 'جلستك جاهزة. باقي تمرين واحد النهاردة.',
          time: '1h',
          targetTab: 0,
        ),
        AppNotification(
          titleEn: 'Great progress!',
          titleAr: 'تقدم رائع!',
          bodyEn: 'Your accuracy improved to 92% this week.',
          bodyAr: 'دقتك زادت لـ 92% الأسبوع ده.',
          time: 'Yesterday',
          read: true,
          targetTab: 2,
        ),
      ];

  int get unread => notifications.where((n) => !n.read).length;
  int get doneCount => done.length;
  double get progress => levelSubmitted ? 0.72 : (done.length >= 3 ? 0.70 : 0.65);
  int get adherence => 88;

  Exercise? get nextExercise {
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

  void requestConnection() {
    connectionRequested = true;
    stage = AppStage.pending;
    notifyListeners();
  }

  void markRead(AppNotification n) {
    n.read = true;
    notifyListeners();
  }

  void markAllRead() {
    for (final n in notifications) {
      n.read = true;
    }
    notifyListeners();
  }

  void setReminder(bool v) {
    reminderOn = v;
    notifyListeners();
  }

  void setReminderTime(TimeOfDay t) {
    reminderTime = t;
    notifyListeners();
  }

  /// Returns true when this exercise was newly completed (points awarded).
  bool completeExercise(Exercise e) {
    final isNew = done.add(e.id);
    if (isNew) points += e.points;
    if (done.length >= MockData.exercises.length) levelSubmitted = true;
    notifyListeners();
    return isNew;
  }

  void reportPain() {
    painReported = true;
    notifications.insert(
      0,
      AppNotification(
        titleEn: 'Pain reported',
        titleAr: 'تم تسجيل ألم',
        bodyEn: 'Dr. Tarek has been notified about your discomfort.',
        bodyAr: 'تم إبلاغ د. طارق بإحساسك بالألم.',
        time: 'Now',
        targetTab: 0,
      ),
    );
    notifyListeners();
  }

  void resetDemo() {
    points = 450;
    levelSubmitted = false;
    painReported = false;
    done = {'ske', 'slr'};
    reminderOn = true;
    reminderTime = const TimeOfDay(hour: 18, minute: 0);
    tab = 0;
    connectionRequested = false;
    notifications = _initialNotifications();
    stage = AppStage.onboarding;
    notifyListeners();
  }
}
