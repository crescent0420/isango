import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/app.dart';
import 'package:isango_app/services/app_services.dart';
import 'package:isango_app/services/calendar.dart';
import 'package:isango_app/services/reminders.dart';

/// Records reminders instead of showing notifications.
class FakeReminders implements Reminders {
  List<PlannedReminder> scheduled = [];
  int permissionRequests = 0;
  bool allow = true;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allow;
  }

  @override
  Future<void> replaceAll(List<PlannedReminder> planned) async =>
      scheduled = List.of(planned);
}

/// Records calendar entries instead of opening a calendar app.
class FakeCalendar implements CalendarService {
  final added = <CalendarEntry>[];

  @override
  Future<bool> add(CalendarEntry entry) async {
    added.add(entry);
    return true;
  }
}

/// "Now" in every app test: Thu 17 Dec 2026, 20:00 in Kigali.
final testNow = DateTime.utc(2026, 12, 17, 18);

/// Who is using the app in a test.
enum As { guest, unverified, student, admin }

class TestApp {
  TestApp._(this.db, this.auth, this.services, this.reminders, this.calendar);

  final FakeFirebaseFirestore db;
  final MockFirebaseAuth auth;
  final AppServices services;
  final FakeReminders reminders;
  final FakeCalendar calendar;

  /// Builds the app on a fake Firestore with the seed categories/campuses.
  /// [withProfile] false makes an account without a profile, like the demo
  /// account created in the Firebase console.
  static Future<TestApp> start(
    WidgetTester tester, {
    As as = As.guest,
    bool withProfile = true,
  }) async {
    final db = FakeFirebaseFirestore();
    for (final (id, name, order) in const [
      ('academic', 'Academic', 1),
      ('sports', 'Sports', 6),
      ('tech', 'Tech', 7),
    ]) {
      await db.collection('categories').doc(id).set({
        'name': name,
        'iconKey': id,
        'active': true,
        'sortOrder': order,
      });
    }
    for (final (id, name, order) in const [
      ('nyarugenge', 'Nyarugenge', 1),
      ('huye', 'Huye', 4),
    ]) {
      await db.collection('campuses').doc(id).set({
        'name': name,
        'active': true,
        'sortOrder': order,
      });
    }

    final signedIn = as != As.guest;
    final auth = MockFirebaseAuth(
      signedIn: signedIn,
      mockUser: MockUser(
        uid: 'me',
        email: 'me@ur.ac.rw',
        displayName: 'Aline Uwase',
        isEmailVerified: as != As.unverified,
      ),
    );
    if (signedIn && withProfile) {
      await db.collection('users').doc('me').set({
        'fullName': 'Aline Uwase',
        'email': 'me@ur.ac.rw',
        'role': as == As.admin ? 'admin' : 'student',
        'remindersOn': true,
        'pendingCount': 0,
        'createdAt': Timestamp.fromDate(testNow),
        'updatedAt': Timestamp.fromDate(testNow),
      });
    }

    final reminders = FakeReminders();
    final calendar = FakeCalendar();
    final services = AppServices(
      firebaseAuth: auth,
      firestore: db,
      clock: () => testNow,
      reminders: reminders,
      calendar: calendar,
    );
    // Phone-sized screen so the bottom navigation and lists look real.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(IsangoApp(services: services));
    await tester.pumpAndSettle();
    return TestApp._(db, auth, services, reminders, calendar);
  }

  /// Adds an event directly to the database (as if submitted earlier).
  Future<void> addEvent(
    String id, {
    String title = 'Tech Talk on AI',
    String status = 'approved',
    String categoryId = 'tech',
    DateTime? startAt,
    String submittedBy = 'someone',
    String? posterUrl,
  }) {
    final start = startAt ?? DateTime.utc(2026, 12, 20, 12);
    return db.collection('events').doc(id).set({
      'title': title,
      'titleWords': title.toLowerCase().split(' '),
      'description': 'An evening talk about AI tools for students.',
      'categoryId': categoryId,
      'campusId': 'nyarugenge',
      'venue': 'Muhabura Hall',
      'startAt': Timestamp.fromDate(start),
      'endAt': Timestamp.fromDate(start.add(const Duration(hours: 2))),
      'organizerName': 'UR Tech Club',
      'registrationUrl': null,
      'posterUrl': ?posterUrl,
      'status': status,
      'submittedBy': submittedBy,
      'submitterName': 'Student Two',
      'reviewedBy': null,
      'reviewedAt': null,
      'rejectionReason': null,
      'createdAt': Timestamp.fromDate(testNow),
      'updatedAt': Timestamp.fromDate(testNow),
    });
  }
}

/// Taps a bottom navigation tab by its label.
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}
