import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:khotwa/core/khotwa_store.dart';
import 'package:khotwa/core/models/role.dart';
import 'package:khotwa/main.dart';
import 'package:khotwa/mock_data.dart';

/// Renders the doctor console and the patient app at the three breakpoints the
/// layout claims to support, and fails on any overflow or layout exception.
void main() {
  Future<void> pumpApp(
    WidgetTester tester,
    Size size, {
    required Role role,
    bool arabic = false,
    AppStage stage = AppStage.home,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final store = KhotwaStore.demo();
    store.setRole(role);
    final state = AppState(store: store)
      ..isAr = arabic
      ..stage = stage;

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
    await tester.pump(const Duration(milliseconds: 400));
  }

  const desktop = Size(1280, 900);
  const tablet = Size(834, 1112);
  const phone = Size(390, 844);

  testWidgets('doctor dashboard lays out on desktop', (tester) async {
    await pumpApp(tester, desktop, role: Role.doctor);

    expect(find.text('Welcome back, Dr. Tarek'), findsOneWidget);
    expect(find.text('KH-4092'), findsOneWidget);
    expect(find.text('Connected patients'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('doctor dashboard lays out on tablet', (tester) async {
    await pumpApp(tester, tablet, role: Role.doctor);

    expect(find.text('KH-4092'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('doctor dashboard lays out on a phone', (tester) async {
    await pumpApp(tester, phone, role: Role.doctor);

    expect(find.text('KH-4092'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('doctor dashboard lays out in Arabic on a phone', (tester) async {
    await pumpApp(tester, phone, role: Role.doctor, arabic: true);

    expect(find.text('KH-4092'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('connection requests lays out and opens a request', (tester) async {
    await pumpApp(tester, desktop, role: Role.doctor);

    await tester.tap(find.text('Requests').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Mahmoud Fathy'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('patient home and pending screens lay out on a phone',
      (tester) async {
    await pumpApp(tester, phone, role: Role.patient);
    expect(find.text('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpApp(tester, phone, role: Role.patient, stage: AppStage.pending);
    expect(find.textContaining('Waiting for'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('accepting in the doctor console unlocks the patient app',
      (tester) async {
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final store = KhotwaStore.demo();
    store.sendConnectionRequest(code: 'KH-4092');
    final state = AppState(store: store)..stage = AppStage.pending;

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
    expect(find.textContaining('Waiting for'), findsOneWidget);

    // Doctor accepts the request in the shared store.
    store.setRole(Role.doctor);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    store.acceptRequest(store.requestFor(store.currentPatientId)!.id);

    // Back on the patient side the pending screen is replaced by the dashboard.
    store.setRole(Role.patient);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('Waiting for'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
