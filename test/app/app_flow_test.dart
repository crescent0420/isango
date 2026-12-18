import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/screens/auth/sign_in_screen.dart';
import 'package:isango_app/screens/submit/event_form_screen.dart';

import 'test_app.dart';

void main() {
  group('guest', () {
    testWidgets('opens on Home and sees only approved upcoming events', (
      tester,
    ) async {
      final app = await TestApp.start(tester);
      await app.addEvent('a', title: 'Tech Talk on AI');
      await app.addEvent('p', title: 'Pending Party', status: 'pending');
      await app.addEvent(
        'old',
        title: 'Last Week Lecture',
        startAt: DateTime.utc(2026, 12, 10),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SignInScreen), findsNothing);
      expect(find.text('Tech Talk on AI'), findsOneWidget);
      expect(find.text('Pending Party'), findsNothing);
      expect(find.text('Last Week Lecture'), findsNothing);
      // Shown in Kigali time: 12:00 UTC is 14:00 in Kigali.
      expect(find.textContaining('Sun 20 Dec 2026, 14:00 - 16:00'), findsOne);
    });

    testWidgets('search and category filters narrow the feed', (tester) async {
      final app = await TestApp.start(tester);
      await app.addEvent('a', title: 'Tech Talk on AI');
      await app.addEvent('b', title: 'Football Final', categoryId: 'sports');
      await tester.pumpAndSettle();

      final sports = find.widgetWithText(FilterChip, 'Sports');
      await tester.scrollUntilVisible(
        sports,
        100,
        scrollable: find.descendant(
          of: find.byWidgetPredicate(
            (w) => w is ListView && w.scrollDirection == Axis.horizontal,
          ),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(sports);
      await tester.pumpAndSettle();
      await tester.tap(sports);
      await tester.pumpAndSettle();
      expect(find.text('Football Final'), findsOneWidget);
      expect(find.text('Tech Talk on AI'), findsNothing);

      await tester.tap(sports);
      await tester.enterText(find.byKey(const Key('feedSearch')), 'talk');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('Tech Talk on AI'), findsOneWidget);
      expect(find.text('Football Final'), findsNothing);

      await tester.enterText(find.byKey(const Key('feedSearch')), 'opera');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('No matching events'), findsOneWidget);
    });

    testWidgets('Saved asks to sign in, and Back from sign-in returns home '
        'still as a guest (old bug: Back skipped sign-in)', (tester) async {
      await TestApp.start(tester);
      await openTab(tester, 'Saved');
      expect(find.text('Save events you care about'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('browseAsGuest')));
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsNothing);
      expect(find.text('Save events you care about'), findsOneWidget);
    });

    testWidgets('event details offer "Sign in to save"', (tester) async {
      final app = await TestApp.start(tester);
      await app.addEvent('a');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tech Talk on AI'));
      await tester.pumpAndSettle();
      expect(find.text('About this event'), findsOneWidget);
      expect(find.text('UR Tech Club'), findsOneWidget);
      expect(find.text('Sign in to save'), findsOneWidget);
    });

    testWidgets('an event with a poster shows it in the feed and details', (
      tester,
    ) async {
      final app = await TestApp.start(tester);
      await app.addEvent('a', posterUrl: 'https://example.com/poster.jpg');
      await app.addEvent('b', title: 'Chess Night');
      await tester.pumpAndSettle();

      // Only the event with a poster gets one on its card.
      expect(find.byKey(const Key('eventPosterImage')), findsOneWidget);

      await tester.tap(find.text('Tech Talk on AI'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('eventPosterImage')), findsOneWidget);
    });

    testWidgets('"Add to calendar" works without an account', (tester) async {
      final app = await TestApp.start(tester);
      await app.addEvent('a');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tech Talk on AI'));
      await tester.pumpAndSettle();

      final button = find.byKey(const Key('addToCalendar'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      final entry = app.calendar.added.single;
      expect(entry.title, 'Tech Talk on AI');
      expect(
        entry.location,
        'Muhabura Hall, Nyarugenge campus, University of Rwanda',
      );
      expect(entry.startAt, DateTime.utc(2026, 12, 20, 12));
      expect(entry.description, contains('Organizer: UR Tech Club'));
    });
  });

  testWidgets('unverified user is asked to verify before saving', (
    tester,
  ) async {
    await TestApp.start(tester, as: As.unverified);
    await openTab(tester, 'Saved');
    expect(find.text('Verify your email first'), findsOneWidget);
  });

  group('student', () {
    testWidgets('saves an event and finds it in Saved', (tester) async {
      final app = await TestApp.start(tester, as: As.student);
      await app.addEvent('a');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tech Talk on AI'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('saveEvent')));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsWidgets);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await openTab(tester, 'Saved');
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('Tech Talk on AI'), findsWidgets);

      final saved = await app.db
          .collection('users')
          .doc('me')
          .collection('savedEvents')
          .get();
      expect(saved.docs.single.id, 'a');

      // A reminder 1 hour before (12:00 UTC start -> 11:00 UTC), and the
      // app asked once for notification permission.
      expect(app.reminders.permissionRequests, 1);
      expect(app.reminders.scheduled.single.eventId, 'a');
      expect(app.reminders.scheduled.single.at, DateTime.utc(2026, 12, 20, 11));
    });

    testWidgets('turning reminders off removes them', (tester) async {
      final app = await TestApp.start(tester, as: As.student);
      await app.addEvent('a');
      await app.services.saved.save(
        'me',
        (await app.services.events.getEvent('a'))!,
      );
      await tester.pumpAndSettle();
      expect(app.reminders.scheduled, hasLength(1));

      await openTab(tester, 'Settings');
      await tester.tap(find.byKey(const Key('remindersSwitch')));
      await tester.pumpAndSettle();
      expect(app.reminders.scheduled, isEmpty);

      await tester.tap(find.byKey(const Key('remindersSwitch')));
      await tester.pumpAndSettle();
      expect(app.reminders.scheduled, hasLength(1));
      expect(app.reminders.permissionRequests, 1, reason: 'asked on turn-on');
    });

    testWidgets('signing out clears reminders', (tester) async {
      final app = await TestApp.start(tester, as: As.student);
      await app.addEvent('a');
      await app.services.saved.save(
        'me',
        (await app.services.events.getEvent('a'))!,
      );
      await tester.pumpAndSettle();
      await openTab(tester, 'Settings');
      await tester.tap(find.byKey(const Key('signOut')));
      await tester.pumpAndSettle();
      expect(app.reminders.scheduled, isEmpty);
    });

    testWidgets('submit form checks fields, then submits as Pending', (
      tester,
    ) async {
      final app = await TestApp.start(tester, as: As.student);
      await openTab(tester, 'Submit');
      await tester.tap(find.byKey(const Key('newEvent')));
      await tester.pumpAndSettle();

      final save = find.byKey(const Key('saveEventForm'));
      await scrollToInForm(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      await scrollToInForm(
        tester,
        find.byKey(const Key('fieldTitle')),
        up: true,
      );
      expect(find.text('Title must be at least 5 characters'), findsOneWidget);
      expect(find.text('Pick a category'), findsOneWidget);

      await fill(tester, 'fieldTitle', 'Robotics Club Open Day');
      await scrollToInForm(tester, find.byKey(const Key('fieldCategory')));
      await tester.tap(find.byKey(const Key('fieldCategory')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tech').last);
      await tester.pumpAndSettle();
      await scrollToInForm(tester, find.byKey(const Key('fieldCampus')));
      await tester.tap(find.byKey(const Key('fieldCampus')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Huye').last);
      await tester.pumpAndSettle();
      await fill(tester, 'fieldVenue', 'Main Hall');

      // Start: tomorrow (the picker's default), at the default time.
      await scrollToInForm(tester, find.byKey(const Key('fieldStart')));
      await tester.tap(find.byKey(const Key('fieldStart')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      // End: defaults to 2 hours after the start.
      await scrollToInForm(tester, find.byKey(const Key('fieldEnd')));
      await tester.tap(find.byKey(const Key('fieldEnd')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await fill(tester, 'fieldOrganizer', 'UR Robotics');
      await fill(
        tester,
        'fieldDescription',
        'Come and see what the robotics club builds.',
      );
      await fill(tester, 'fieldLink', 'http://x');
      await scrollToInForm(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Link must start with https://'), findsOneWidget);

      await fill(tester, 'fieldLink', '');
      // No preview until the poster link is a valid https link.
      await fill(tester, 'fieldPoster', 'poster.jpg');
      await scrollToInForm(tester, save);
      expect(find.byKey(const Key('posterPreview')), findsNothing);
      await fill(tester, 'fieldPoster', 'https://example.com/poster.jpg');
      await scrollToInForm(tester, save);
      expect(find.byKey(const Key('posterPreview')), findsOneWidget);
      await scrollToInForm(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.text('My submissions'), findsOneWidget);
      expect(find.text('Robotics Club Open Day'), findsOneWidget);
      expect(find.text('Pending review'), findsOneWidget);
      final events = await app.db.collection('events').get();
      expect(events.docs.single.data()['status'], 'pending');
      expect(events.docs.single.data()['campusId'], 'huye');
      expect(
        events.docs.single.data()['posterUrl'],
        'https://example.com/poster.jpg',
      );
    });

    testWidgets('can withdraw a pending submission', (tester) async {
      final app = await TestApp.start(tester, as: As.student);
      await app.addEvent('mine', status: 'pending', submittedBy: 'me');
      await openTab(tester, 'Submit');
      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Withdraw'));
      await tester.pumpAndSettle();
      expect(find.text('Withdrawn'), findsOneWidget);
    });

    testWidgets('has no Review tab and can sign out', (tester) async {
      await TestApp.start(tester, as: As.student);
      expect(find.text('Review'), findsNothing);
      await openTab(tester, 'Settings');
      expect(find.text('Aline Uwase'), findsOneWidget);
      await tester.tap(find.byKey(const Key('signOut')));
      await tester.pumpAndSettle();
      expect(find.text('You are browsing as a guest'), findsOneWidget);
    });
  });

  group('admin', () {
    testWidgets('approves from the review queue; event reaches the feed', (
      tester,
    ) async {
      final app = await TestApp.start(tester, as: As.admin);
      await app.addEvent('p', title: 'Career Fair 2027', status: 'pending');
      await openTab(tester, 'Review');
      expect(find.text('Submitted by Student Two'), findsOneWidget);

      await tester.tap(find.byKey(const Key('approve-p')));
      await tester.pumpAndSettle();
      expect(find.text('All caught up'), findsOneWidget);

      await openTab(tester, 'Home');
      expect(find.text('Career Fair 2027'), findsOneWidget);
    });

    testWidgets('rejecting needs a reason', (tester) async {
      final app = await TestApp.start(tester, as: As.admin);
      await app.addEvent('p', status: 'pending');
      await openTab(tester, 'Review');

      await tester.tap(find.byKey(const Key('reject-p')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmReject')));
      await tester.pumpAndSettle();
      expect(
        find.text('Reason must be at least 10 characters'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('rejectReason')),
        'Please add the room number.',
      );
      await tester.tap(find.byKey(const Key('confirmReject')));
      await tester.pumpAndSettle();
      final doc = await app.db.collection('events').doc('p').get();
      expect(doc.data()!['status'], 'rejected');
      expect(doc.data()!['rejectionReason'], 'Please add the room number.');
    });
  });
}

/// Scrolls the submit form until [target] is on screen (the form's list
/// only builds the fields that are visible).
Future<void> scrollToInForm(
  WidgetTester tester,
  Finder target, {
  bool up = false,
}) async {
  await tester.scrollUntilVisible(
    target,
    up ? -200 : 200,
    scrollable: find
        .descendant(
          of: find.byType(EventFormScreen),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

/// Scrolls to a form field and types into it.
Future<void> fill(WidgetTester tester, String key, String text) async {
  final field = find.byKey(Key(key));
  if (field.evaluate().isEmpty) {
    // Try below first, then above.
    try {
      await scrollToInForm(tester, field);
    } catch (_) {
      await scrollToInForm(tester, field, up: true);
    }
  }
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
}
