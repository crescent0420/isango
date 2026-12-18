import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

/// Flutter's built-in accessibility checks on the main screens:
/// - text contrast at least 4.5:1 (3:1 for large text), WCAG AA
/// - tap targets at least 48x48 (Android) and 44x44 (iPhone)
/// - every tappable thing has a label for screen readers
Future<void> expectAccessible(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
}

void main() {
  testWidgets('Home feed (guest)', (tester) async {
    final handle = tester.ensureSemantics();
    final app = await TestApp.start(tester);
    await app.addEvent('a');
    await app.addEvent('b', title: 'Chess Night', categoryId: 'sports');
    await tester.pumpAndSettle();
    await expectAccessible(tester);
    handle.dispose();
  });

  testWidgets('Event details (guest)', (tester) async {
    final handle = tester.ensureSemantics();
    final app = await TestApp.start(tester);
    await app.addEvent('a');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tech Talk on AI'));
    await tester.pumpAndSettle();
    await expectAccessible(tester);
    handle.dispose();
  });

  testWidgets('Submit tab and form (student)', (tester) async {
    final handle = tester.ensureSemantics();
    await TestApp.start(tester, as: As.student);
    await openTab(tester, 'Submit');
    await expectAccessible(tester);
    await tester.tap(find.text('Submit a new event'));
    await tester.pumpAndSettle();
    await expectAccessible(tester);
    handle.dispose();
  });

  testWidgets('Settings and Review (admin)', (tester) async {
    final handle = tester.ensureSemantics();
    final app = await TestApp.start(tester, as: As.admin);
    await app.addEvent('p', status: 'pending');
    await openTab(tester, 'Review');
    await expectAccessible(tester);
    await openTab(tester, 'Settings');
    await expectAccessible(tester);
    handle.dispose();
  });

  testWidgets('Sign in and sign up (guest)', (tester) async {
    final handle = tester.ensureSemantics();
    await TestApp.start(tester);
    await openTab(tester, 'Settings');
    await tester.tap(find.byKey(const Key('settingsSignIn')));
    await tester.pumpAndSettle();
    await expectAccessible(tester);
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    await expectAccessible(tester);
    handle.dispose();
  });
}
