import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:isango_app/screens/event/event_detail_screen.dart';
import 'package:isango_app/screens/submit/event_form_screen.dart';

import 'test_app.dart';

/// Scrolls [screen]'s main list until [finder] is built and visible.
Future<void> scrollTo(WidgetTester tester, Type screen, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .descendant(of: find.byType(screen), matching: find.byType(Scrollable))
        .first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

/// Step 6: flows that the first app tests did not reach.
void main() {
  group('member gate', () {
    testWidgets('an unverified user sees "Verify your email first" (A2)', (
      tester,
    ) async {
      await TestApp.start(tester, as: As.unverified);
      await openTab(tester, 'Saved');
      expect(find.text('Verify your email first'), findsOneWidget);
      await tester.tap(find.text('Verify email'));
      await tester.pumpAndSettle();
      expect(find.textContaining('me@ur.ac.rw'), findsWidgets);
    });

    testWidgets('an account with no profile can create it', (tester) async {
      final app = await TestApp.start(
        tester,
        as: As.student,
        withProfile: false,
      );
      await openTab(tester, 'Saved');
      expect(find.text('Finish setting up'), findsOneWidget);

      await tester.tap(find.text('Create my profile'));
      await tester.pumpAndSettle();
      final profile = await app.db.collection('users').doc('me').get();
      expect(profile.data()!['role'], 'student');
      expect(profile.data()!['fullName'], 'Aline Uwase');
      expect(find.text('Finish setting up'), findsNothing);
    });
  });

  testWidgets('empty lists explain themselves (E5)', (tester) async {
    await TestApp.start(tester, as: As.admin);
    expect(find.text('No upcoming events'), findsOneWidget);
    await openTab(tester, 'Saved');
    expect(find.text('Nothing saved yet'), findsOneWidget);
    await openTab(tester, 'Review');
    expect(find.text('All caught up'), findsOneWidget);
  });

  group('settings', () {
    testWidgets('a guest is offered sign-in', (tester) async {
      await TestApp.start(tester);
      await openTab(tester, 'Settings');
      expect(find.text('You are browsing as a guest'), findsOneWidget);
      expect(find.byKey(const Key('remindersSwitch')), findsNothing);
      await tester.tap(find.byKey(const Key('settingsSignIn')));
      await tester.pumpAndSettle();
      expect(find.text('Sign In'), findsWidgets);
    });

    testWidgets('a student can change their name (P1)', (tester) async {
      final app = await TestApp.start(tester, as: As.student);
      await openTab(tester, 'Settings');
      await tester.tap(find.byTooltip('Change name'));
      await tester.pumpAndSettle();

      final field = find.widgetWithText(TextFormField, 'Full name');
      await tester.enterText(field, 'A');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Name must be at least 2 characters'), findsOneWidget);

      await tester.enterText(field, '  Aline U. ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final profile = await app.db.collection('users').doc('me').get();
      expect(profile.data()!['fullName'], 'Aline U.');
      expect(find.text('Aline U.'), findsOneWidget);
    });
  });

  group('student', () {
    testWidgets('Saved lists past events under "Past" (S1)', (tester) async {
      final app = await TestApp.start(tester, as: As.student);
      await app.addEvent(
        'old',
        title: 'Old Fair',
        startAt: DateTime.utc(2026, 12, 1, 12),
      );
      await app.addEvent('new', title: 'New Talk');
      for (final id in ['old', 'new']) {
        await app.services.saved.save(
          'me',
          (await app.services.events.getEvent(id))!,
        );
      }
      await tester.pumpAndSettle();
      await openTab(tester, 'Saved');

      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('Past'), findsOneWidget);
      final pastY = tester.getTopLeft(find.text('Old Fair')).dy;
      expect(tester.getTopLeft(find.text('New Talk')).dy, lessThan(pastY));
      // No reminder for an event that already happened.
      expect(app.reminders.scheduled.map((r) => r.eventId), ['new']);

      await tester.tap(find.byTooltip('Remove from saved').first);
      await tester.pumpAndSettle();
      final saved = await app.db
          .collection('users')
          .doc('me')
          .collection('savedEvents')
          .get();
      expect(saved.docs, hasLength(1));
    });

    testWidgets('can edit a pending submission (U3)', (tester) async {
      final app = await TestApp.start(tester, as: As.student);
      await app.addEvent('mine', status: 'pending', submittedBy: 'me');
      await tester.pumpAndSettle();
      await openTab(tester, 'Submit');
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Edit event'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('fieldTitle')),
        'Tech Talk on AI, Part 2',
      );
      // Close the keyboard, or the focused field scrolls itself back.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final save = find.byKey(const Key('saveEventForm'));
      await scrollTo(tester, EventFormScreen, save);
      expect(find.text('Save changes'), findsOneWidget);
      await tester.tap(save);
      await tester.pumpAndSettle();

      final doc = await app.db.collection('events').doc('mine').get();
      expect(doc.data()!['title'], 'Tech Talk on AI, Part 2');
      expect(doc.data()!['status'], 'pending');
      expect(find.text('Tech Talk on AI, Part 2'), findsOneWidget);
    });
  });

  group('admin', () {
    testWidgets('unpublishes an approved event from its details (R4)', (
      tester,
    ) async {
      final app = await TestApp.start(tester, as: As.admin);
      await app.addEvent('a');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tech Talk on AI'));
      await tester.pumpAndSettle();

      final unpublish = find.byKey(const Key('unpublish'));
      await scrollTo(tester, EventDetailScreen, unpublish);
      await tester.tap(unpublish);
      await tester.pumpAndSettle();
      // Cancel first: nothing changes.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      var doc = await app.db.collection('events').doc('a').get();
      expect(doc.data()!['status'], 'approved');

      await tester.tap(unpublish);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Unpublish'),
        ),
      );
      await tester.pumpAndSettle();
      doc = await app.db.collection('events').doc('a').get();
      expect(doc.data()!['status'], 'unpublished');
      expect(doc.data()!['reviewedBy'], 'me');
      expect(find.text('Event unpublished.'), findsOneWidget);
    });
  });
}
