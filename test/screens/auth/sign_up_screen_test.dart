import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/core/constants/app_routes.dart';
import 'package:isango_app/core/theme/app_theme.dart';
import 'package:isango_app/data/data_failure.dart';
import 'package:isango_app/screens/auth/sign_up_screen.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.light(),
  home: child,
  routes: {
    AppRoutes.verifyEmail: (context) => Scaffold(
      body: Text('verify for ${ModalRoute.of(context)!.settings.arguments}'),
    ),
  },
);

Future<void> _fill(
  WidgetTester tester, {
  String name = 'Aline Uwase',
  String email = 'aline@stud.ur.ac.rw',
  String password = 'longenough',
  String? confirm,
}) async {
  // A phone-sized but tall window, so the whole form fits on screen.
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pump();
  final fields = find.byType(TextFormField);
  final values = [name, email, password, confirm ?? password];
  for (var i = 0; i < values.length; i++) {
    await tester.ensureVisible(fields.at(i));
    await tester.enterText(fields.at(i), values[i]);
  }
  final submit = find.byKey(const Key('signUpSubmit'));
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('only University of Rwanda emails are accepted (A7)', (
    tester,
  ) async {
    var called = false;
    await tester.pumpWidget(
      _wrap(SignUpScreen(onSubmit: (_, _, _) async => called = true)),
    );
    await _fill(tester, email: 'aline@gmail.com');
    expect(
      find.text('Use your University of Rwanda email (ending in ur.ac.rw)'),
      findsOneWidget,
    );
    expect(called, isFalse);
  });

  testWidgets('password needs 8 characters and must match (A1)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(SignUpScreen(onSubmit: (_, _, _) async {})));
    await _fill(tester, password: 'short', confirm: 'short');
    expect(find.text('Password must be at least 8 characters'), findsOneWidget);

    await _fill(tester, password: 'longenough', confirm: 'different1');
    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('success sends trimmed details and opens Verify Email', (
    tester,
  ) async {
    late List<String> sent;
    await tester.pumpWidget(
      _wrap(
        SignUpScreen(
          onSubmit: (name, email, password) async =>
              sent = [name, email, password],
        ),
      ),
    );
    await _fill(tester, name: '  Aline Uwase ', email: ' aline@ur.ac.rw ');
    expect(sent, ['Aline Uwase', 'aline@ur.ac.rw', 'longenough']);
    expect(find.text('verify for aline@ur.ac.rw'), findsOneWidget);
  });

  testWidgets('shows the plain-English message from the data layer', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        SignUpScreen(
          onSubmit: (_, _, _) async => throw const DataFailure(
            'An account with this email already exists. Try signing in.',
            code: 'email-already-in-use',
          ),
        ),
      ),
    );
    await _fill(tester);
    expect(find.byKey(const Key('signUpError')), findsOneWidget);
    expect(
      find.text('An account with this email already exists. Try signing in.'),
      findsOneWidget,
    );
  });
}
