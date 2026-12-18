import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/core/theme/app_theme.dart';
import 'package:isango_app/screens/auth/verify_email_screen.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget screen) async {
    // Home underneath, so "verified" can pop back to it.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => screen),
              ),
              child: const Text('home'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
  }

  Future<void> tapCheck(WidgetTester tester) async {
    final check = find.byKey(const Key('checkVerified'));
    await tester.ensureVisible(check);
    await tester.tap(check);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the address the link was sent to (A2)', (tester) async {
    await pump(tester, const VerifyEmailScreen(email: 'aline@ur.ac.rw'));
    expect(find.textContaining('aline@ur.ac.rw'), findsOneWidget);
  });

  testWidgets('resend is allowed once a minute', (tester) async {
    var sends = 0;
    await pump(
      tester,
      VerifyEmailScreen(email: 'a@ur.ac.rw', onResend: () async => sends++),
    );
    final resend = find.byKey(const Key('resendVerification'));
    await tester.ensureVisible(resend);
    await tester.tap(resend);
    await tester.pump();
    expect(sends, 1);
    expect(find.text('Resend in 60 s'), findsOneWidget);

    await tester.tap(resend);
    await tester.pump();
    expect(sends, 1, reason: 'button is disabled during the cooldown');

    await tester.pump(const Duration(seconds: 61));
    expect(find.text('Resend Verification Email'), findsOneWidget);
    await tester.tap(resend);
    await tester.pump();
    expect(sends, 2);
    // Let the snack bars and the new countdown finish.
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
  });

  testWidgets('"I\'ve verified" stays when not verified yet', (tester) async {
    await pump(
      tester,
      VerifyEmailScreen(email: 'a@ur.ac.rw', onCheck: () async => false),
    );
    await tapCheck(tester);
    expect(find.textContaining('Not verified yet'), findsOneWidget);
    expect(find.byType(VerifyEmailScreen), findsOneWidget);
  });

  testWidgets('"I\'ve verified" returns home once verified', (tester) async {
    await pump(
      tester,
      VerifyEmailScreen(email: 'a@ur.ac.rw', onCheck: () async => true),
    );
    await tapCheck(tester);
    expect(find.byType(VerifyEmailScreen), findsNothing);
    expect(find.text('Email verified. Welcome to Isango!'), findsOneWidget);
  });
}
