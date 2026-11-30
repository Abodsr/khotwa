import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:khotwa/main.dart';
import 'package:khotwa/mock_data.dart';

void main() {
  testWidgets('KhotwaApp renders splash and transitions to onboarding',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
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
}
