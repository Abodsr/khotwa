import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:khotwa/core/khotwa_store.dart';
import 'package:khotwa/core/models/role.dart';
import 'package:khotwa/main.dart';
import 'package:khotwa/mock_data.dart';

void main() {
  testWidgets('KhotwaApp renders splash and transitions to onboarding',
      (WidgetTester tester) async {
    final store = KhotwaStore.demo();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<KhotwaStore>.value(value: store),
          ChangeNotifierProvider<AppState>(create: (_) => AppState(store: store)),
        ],
        child: const KhotwaApp(),
      ),
    );

    expect(find.text('Khotwa'), findsOneWidget);
    expect(find.text('خطوة'), findsOneWidget);

    // Advance past the 2400ms splash timer so no timers remain pending.
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Skip'), findsOneWidget);
  });

  testWidgets('switching to the doctor role opens the doctor console',
      (WidgetTester tester) async {
    final store = KhotwaStore.demo();
    store.setRole(Role.doctor);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<KhotwaStore>.value(value: store),
          ChangeNotifierProvider<AppState>(create: (_) => AppState(store: store)),
        ],
        child: const KhotwaApp(),
      ),
    );
    await tester.pump();

    expect(find.text('Welcome back, Dr. Tarek'), findsOneWidget);
    expect(find.text('KH-4092'), findsOneWidget);
  });
}
