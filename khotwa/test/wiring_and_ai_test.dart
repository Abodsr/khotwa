import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:khotwa/ai_session_screen.dart';
import 'package:khotwa/core/khotwa_store.dart';
import 'package:khotwa/core/models/role.dart';
import 'package:khotwa/core/models/session_log.dart';
import 'package:khotwa/main.dart';
import 'package:khotwa/mock_data.dart';

void main() {
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (call) async {
        if (call.method == 'requestPermissions') {
          // PermissionStatus.denied (0) for camera (1).
          return <int, int>{1: 0};
        }
        return null;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      null,
    );
  });
  Future<(KhotwaStore, AppState)> pumpPatientApp(
    WidgetTester tester, {
    AppStage stage = AppStage.home,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final store = KhotwaStore.demo();
    store.setRole(Role.patient);
    final state = AppState(store: store)..stage = stage;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<KhotwaStore>.value(value: store),
          ChangeNotifierProvider<AppState>.value(value: state),
        ],
        child: const KhotwaApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    return (store, state);
  }

  testWidgets(
      'AI session falls back to demo mode, logs session, and updates doctor store',
      (tester) async {
    final (store, state) = await pumpPatientApp(tester);
    final sessionsBefore = store.sessionsFor(store.currentPatientId).length;
    final pointsBefore = store.patientPoints;

    // Launch AI session from HomeDashboard ("Start Session" picks Wall Sits).
    await tester.tap(find.text('Start Session'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.byType(AiSessionScreen), findsOneWidget);
    expect(find.text('Bodyweight Squat'), findsOneWidget);
    expect(find.text('Ready — squat down slowly.'), findsOneWidget);
    expect(find.text('DEMO'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Triggering form suggestions shows feedback directly.
    await tester.tap(find.text('Go Lower'));
    await tester.pump();
    expect(find.text('Go lower! Reach 90° knee angle.'), findsOneWidget);

    await tester.tap(find.text('Back Lean'));
    await tester.pump();
    expect(find.text('Keep your back straighter!'), findsOneWidget);

    // Complete the 10 reps using the squat demo control button.
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.text('+1 Good Squat'));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ExerciseCompletedScreen), findsOneWidget);
    expect(store.patientPoints, pointsBefore + 50);
    expect(store.levelAwaitingApproval, isTrue);

    final sessionsAfter = store.sessionsFor(store.currentPatientId);
    expect(sessionsAfter.length, sessionsBefore + 1);
    expect(sessionsAfter.first.status, SessionStatus.completed);
    expect(sessionsAfter.first.correctReps, 10);

    // Finish Level 2 -> Level2CompletedScreen shows awaiting doctor approval.
    await tester.tap(find.text('Finish Level 2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(Level2CompletedScreen), findsOneWidget);
    expect(find.textContaining('Approval'), findsWidgets);
    expect(state.doneCount, 3);
  });

  testWidgets('doctor plan edits and level approval sync live to patient UI',
      (tester) async {
    final (store, state) = await pumpPatientApp(tester);

    // Doctor edits plan title.
    store.updatePlanSettings(
      patientId: store.currentPatientId,
      titleEn: 'Custom Knee Recovery',
    );
    await tester.pump();

    expect(find.text('Custom Knee Recovery'), findsOneWidget);

    // Complete Level 2 and approve it as doctor -> Level 3 unlocks with exercises.
    store.completeExercise(libraryId: 'squat', points: 50);
    store.approveLevel(store.currentPatientId);
    state.setTab(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Custom Knee Recovery • Dr. Tarek El-Mansoury'),
        findsOneWidget);
    expect(find.text('Step-Ups'), findsOneWidget);
    expect(find.text('Single-Leg Balance'), findsOneWidget);
    expect(state.nextExercise?.id, 'step-ups');
    expect(tester.takeException(), isNull);
  });

  test('patient progress notification points to Progress tab (index 3)', () {
    final store = KhotwaStore.demo();
    final progressNote = store.patientNotifications.firstWhere(
      (n) => n.id == 'pn-3',
    );
    expect(progressNote.targetTab, 3);
  });
}
