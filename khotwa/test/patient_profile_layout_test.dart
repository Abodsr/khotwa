import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:khotwa/core/khotwa_store.dart';
import 'package:khotwa/core/models/role.dart';
import 'package:khotwa/main.dart';
import 'package:khotwa/mock_data.dart';

/// Step 3 checks: the My Patients list, its search and filters, the detailed
/// profile tabs, and the two doctor actions that have to reach the patient app.
void main() {
  Future<KhotwaStore> pumpApp(
    WidgetTester tester,
    Size size, {
    required Role role,
    bool arabic = false,
    AppStage stage = AppStage.home,
    KhotwaStore? store,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final shared = store ?? KhotwaStore.demo();
    shared.setRole(role);
    final state = AppState(store: shared)
      ..isAr = arabic
      ..stage = stage;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<KhotwaStore>.value(value: shared),
          ChangeNotifierProvider<AppState>.value(value: state),
        ],
        child: const KhotwaApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return shared;
  }

  Future<void> openPatients(WidgetTester tester) async {
    await tester.tap(find.text('Patients').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> openProfile(WidgetTester tester, String name) async {
    await tester.tap(find.text(name).first);
    await tester.pumpAndSettle();
  }

  const desktop = Size(1280, 900);
  const tablet = Size(834, 1112);
  const phone = Size(390, 844);

  testWidgets('My Patients lists the connected roster', (tester) async {
    await pumpApp(tester, desktop, role: Role.doctor);
    await openPatients(tester);

    expect(find.text('My Patients'), findsOneWidget);
    expect(find.text('Mona Adel'), findsOneWidget);
    expect(find.text('Omar Khaled'), findsOneWidget);
    // Pending and rejected requests are not patients yet.
    expect(find.text('Mahmoud Fathy'), findsNothing);
    expect(find.text('Karim Nabil'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search narrows the roster by name', (tester) async {
    await pumpApp(tester, desktop, role: Role.doctor);
    await openPatients(tester);

    await tester.enterText(find.byType(TextField).first, 'mona');
    await tester.pump();

    expect(find.text('Mona Adel'), findsOneWidget);
    expect(find.text('Omar Khaled'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search also matches a diagnosis', (tester) async {
    await pumpApp(tester, desktop, role: Role.doctor);
    await openPatients(tester);

    await tester.enterText(find.byType(TextField).first, 'shoulder');
    await tester.pump();

    expect(find.text('Omar Khaled'), findsOneWidget);
    expect(find.text('Mona Adel'), findsNothing);
  });

  testWidgets('the paused filter is empty until a plan is paused',
      (tester) async {
    await pumpApp(tester, desktop, role: Role.doctor);
    await openPatients(tester);

    await tester.tap(find.text('Paused plan (0)'));
    await tester.pump();

    expect(find.text('Nothing in this filter'), findsOneWidget);
    expect(find.text('Mona Adel'), findsNothing);

    await tester.tap(find.text('Show all patients'));
    await tester.pump();
    expect(find.text('Mona Adel'), findsOneWidget);
  });

  testWidgets('the needs-attention filter matches the dashboard feed',
      (tester) async {
    final store = await pumpApp(tester, desktop, role: Role.doctor);
    await openPatients(tester);

    final flagged = store.connectedPatients
        .where((p) => store.needsAttention(p.id))
        .toList();
    expect(flagged, isNotEmpty);

    await tester.tap(find.text('Needs attention (${flagged.length})'));
    await tester.pump();

    for (final patient in flagged) {
      expect(find.text(patient.nameEn), findsOneWidget);
    }
    final calm = store.connectedPatients
        .where((p) => !store.needsAttention(p.id))
        .toList();
    for (final patient in calm) {
      expect(find.text(patient.nameEn), findsNothing);
    }
  });

  testWidgets('the profile opens with its three tabs on desktop',
      (tester) async {
    await pumpApp(tester, desktop, role: Role.doctor);
    await openPatients(tester);
    await openProfile(tester, 'Mona Adel');

    expect(find.text('Active plan'), findsOneWidget);
    expect(find.text('Session history'), findsOneWidget);
    expect(find.text('Progress analytics'), findsOneWidget);
    expect(find.text('Total points'), findsOneWidget);
    expect(find.text('Adherence'), findsOneWidget);
    expect(find.text('Completion'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Session history'));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Progress analytics'));
    await tester.pumpAndSettle();
    expect(find.text('Form accuracy trend'), findsOneWidget);
    expect(find.text('Session attendance'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the profile lays out on a tablet', (tester) async {
    await pumpApp(tester, tablet, role: Role.doctor);
    await openPatients(tester);
    await openProfile(tester, 'Mona Adel');
    expect(find.text('Active plan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the profile lays out on a phone', (tester) async {
    await pumpApp(tester, phone, role: Role.doctor);
    await openPatients(tester);
    await openProfile(tester, 'Mona Adel');
    expect(find.text('Active plan'), findsOneWidget);
    expect(find.text('Total points'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the profile lays out in Arabic on a phone', (tester) async {
    await pumpApp(tester, phone, role: Role.doctor, arabic: true);
    await tester.tap(find.text('المرضى').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('المرضى'), findsWidgets);
    await openProfile(tester, 'منى عادل');
    expect(find.text('الخطة النشطة'), findsOneWidget);
    expect(find.text('مجموع النقاط'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('approving the next level from the profile unlocks it',
      (tester) async {
    final store = await pumpApp(tester, desktop, role: Role.doctor);
    await openPatients(tester);
    await openProfile(tester, 'Mona Adel');

    final plan = store.planFor('p-mona')!;
    expect(plan.awaitingLevelApproval, isTrue);
    final before = plan.levelNumber;

    await tester.ensureVisible(find.text('Approve Level ${before + 1}'));
    await tester.tap(find.text('Approve Level ${before + 1}').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(plan.levelNumber, before + 1);
    expect(plan.awaitingLevelApproval, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pausing a plan from the profile reaches the patient app',
      (tester) async {
    final store = KhotwaStore.demo();
    store.sendConnectionRequest(code: 'KH-4092');
    store.acceptRequest(store.requestFor(store.currentPatientId)!.id);

    await pumpApp(tester, desktop, role: Role.doctor, store: store);
    await openPatients(tester);
    await openProfile(tester, 'Ahmed Hassan');

    await tester.ensureVisible(find.text('Pause plan'));
    await tester.tap(find.text('Pause plan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(store.isPlanPaused(store.currentPatientId), isTrue);
    expect(find.text('Resume plan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the patient plan tab shows the pause banner', (tester) async {
    final store = KhotwaStore.demo();
    store.sendConnectionRequest(code: 'KH-4092');
    store.acceptRequest(store.requestFor(store.currentPatientId)!.id);
    store.pausePlan(store.currentPatientId);

    await pumpApp(tester, phone, role: Role.patient, store: store);
    await tester.tap(find.text('My Plan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Treatment plan paused by doctor'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
