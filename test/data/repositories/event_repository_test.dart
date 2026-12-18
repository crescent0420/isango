import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/data/data_failure.dart';
import 'package:isango_app/data/models/event.dart';
import 'package:isango_app/data/models/event_status.dart';
import 'package:isango_app/data/repositories/event_repository.dart';
import 'package:isango_app/data/repositories/user_repository.dart';

import 'helpers.dart';

void main() {
  late FakeFirebaseFirestore db;
  late EventRepository events;
  late UserRepository users;

  setUp(() async {
    db = FakeFirebaseFirestore();
    events = EventRepository(db, clock: clock);
    users = UserRepository(db);
    await seedStudent(db, 'stu');
  });

  Future<Map<String, dynamic>> userDoc(String uid) async =>
      (await db.collection('users').doc(uid).get()).data()!;

  Future<Event> submitOne({String title = 'Tech Talk: AI and You'}) async {
    final author = (await users.getProfile('stu'))!;
    final id = await events.submit(author, goodDraft(title: title));
    return (await events.getEvent(id))!;
  }

  group('submit', () {
    test('writes a pending event and adds 1 to the counter', () async {
      final event = await submitOne();
      expect(event.status, EventStatus.pending);
      expect(event.submittedBy, 'stu');
      expect(event.submitterName, 'Student stu');
      expect(event.registrationUrl, isNull, reason: 'blank link -> null');
      expect(event.title, 'Tech Talk: AI and You');

      final raw = (await db.collection('events').doc(event.id).get()).data()!;
      expect(raw['startAt'], isA<Timestamp>());
      expect(raw['titleWords'], ['tech', 'talk', 'ai', 'and', 'you']);

      final user = await userDoc('stu');
      expect(user['pendingCount'], 1);
      expect(user['counterEventId'], event.id);
    });

    test('sends the fields the security rules require and allow', () async {
      final event = await submitOne();
      final raw = (await db.collection('events').doc(event.id).get()).data()!;

      // Read both lists from firestore.rules so the two can never drift
      // apart. hasAll = must be sent; hasOnly = may be sent. posterUrl is
      // the one optional field, so phones on an older version still work.
      final rules = File('firestore.rules').readAsStringSync();
      Set<String> keysIn(String call) {
        final list = RegExp(
          'keys\\(\\)\\.$call\\(\\[(\'title\'[^\\]]*)\\]\\)',
        ).firstMatch(rules)!.group(1)!;
        return RegExp(
          r"'(\w+)'",
        ).allMatches(list).map((m) => m.group(1)!).toSet();
      }

      final required = keysIn('hasAll');
      final allowed = keysIn('hasOnly');
      expect(required, hasLength(18));
      expect(allowed.difference(required), {'posterUrl'});
      expect(raw.keys.toSet(), allowed);
    });

    test('refuses a sixth pending event', () async {
      await db.collection('users').doc('stu').update({'pendingCount': 5});
      final author = (await users.getProfile('stu'))!;
      await expectLater(
        events.submit(author, goodDraft()),
        throwsA(
          isA<DataFailure>().having((f) => f.code, 'code', 'too-many-pending'),
        ),
      );
      expect((await db.collection('events').get()).docs, isEmpty);
    });

    test('refuses an invalid draft before writing anything', () async {
      final author = (await users.getProfile('stu'))!;
      await expectLater(
        events.submit(author, goodDraft(title: 'Hi')),
        throwsA(
          isA<DataFailure>().having((f) => f.code, 'code', 'invalid-event'),
        ),
      );
      expect((await userDoc('stu'))['pendingCount'], 0);
    });
  });

  group('leaving pending', () {
    test('withdraw sets withdrawn and takes 1 off the counter', () async {
      final event = await submitOne();
      await events.withdraw(event);
      expect((await events.getEvent(event.id))!.status, EventStatus.withdrawn);
      expect((await userDoc('stu'))['pendingCount'], 0);
    });

    test('approve records the reviewer', () async {
      final event = await submitOne();
      await events.approve(event, adminUid: 'boss');
      final after = (await events.getEvent(event.id))!;
      expect(after.status, EventStatus.approved);
      expect(after.reviewedBy, 'boss');
      expect(after.reviewedAt, isNotNull);
      expect((await userDoc('stu'))['pendingCount'], 0);
    });

    test('reject needs a reason of at least 10 characters', () async {
      final event = await submitOne();
      await expectLater(
        events.reject(event, adminUid: 'boss', reason: 'no'),
        throwsA(isA<DataFailure>()),
      );
      await events.reject(
        event,
        adminUid: 'boss',
        reason: '  Please add the room number.  ',
      );
      final after = (await events.getEvent(event.id))!;
      expect(after.status, EventStatus.rejected);
      expect(after.rejectionReason, 'Please add the room number.');
      expect((await userDoc('stu'))['pendingCount'], 0);
    });

    test('a decided event cannot be withdrawn or approved again', () async {
      final event = await submitOne();
      await events.approve(event, adminUid: 'boss');
      final approved = (await events.getEvent(event.id))!;
      final badMove = throwsA(
        isA<DataFailure>().having((f) => f.code, 'code', 'bad-status-move'),
      );
      await expectLater(events.withdraw(approved), badMove);
      await expectLater(events.approve(approved, adminUid: 'boss'), badMove);
      expect((await userDoc('stu'))['pendingCount'], 0, reason: 'no -1 twice');
    });

    test('unpublish works only on approved events', () async {
      final event = await submitOne();
      await expectLater(
        events.unpublish(event, adminUid: 'boss'),
        throwsA(isA<DataFailure>()),
      );
      await events.approve(event, adminUid: 'boss');
      await events.unpublish(
        (await events.getEvent(event.id))!,
        adminUid: 'boss',
      );
      expect(
        (await events.getEvent(event.id))!.status,
        EventStatus.unpublished,
      );
    });

    test('editPending changes the fields and keeps the status', () async {
      final event = await submitOne();
      await events.editPending(event.id, goodDraft(title: 'Robotics Day'));
      final after = (await events.getEvent(event.id))!;
      expect(after.title, 'Robotics Day');
      expect(after.status, EventStatus.pending);
      final raw = (await db.collection('events').doc(event.id).get()).data()!;
      expect(raw['titleWords'], ['robotics', 'day']);
    });
  });

  group('reading', () {
    Future<void> addEvent(
      String id, {
      required EventStatus status,
      required DateTime startAt,
      String categoryId = 'tech',
      String title = 'Tech Talk',
      String submittedBy = 'stu',
      DateTime? createdAt,
    }) => db.collection('events').doc(id).set({
      'title': title,
      'titleWords': title.toLowerCase().split(' '),
      'description': 'An evening talk about AI tools for students.',
      'categoryId': categoryId,
      'campusId': 'nyarugenge',
      'venue': 'Muhabura Hall',
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(startAt.add(const Duration(hours: 2))),
      'organizerName': 'UR Tech Club',
      'registrationUrl': null,
      'status': status.value,
      'submittedBy': submittedBy,
      'submitterName': 'Student',
      'reviewedBy': null,
      'reviewedAt': null,
      'rejectionReason': null,
      'createdAt': Timestamp.fromDate(createdAt ?? testNow),
      'updatedAt': Timestamp.fromDate(testNow),
    });

    test('feed shows only approved, upcoming events, soonest first', () async {
      await addEvent(
        'later',
        status: EventStatus.approved,
        startAt: DateTime.utc(2027, 2, 1),
      );
      await addEvent(
        'soon',
        status: EventStatus.approved,
        startAt: DateTime.utc(2026, 12, 20),
      );
      await addEvent(
        'past',
        status: EventStatus.approved,
        startAt: DateTime.utc(2026, 12, 1),
      );
      await addEvent(
        'waiting',
        status: EventStatus.pending,
        startAt: DateTime.utc(2026, 12, 21),
      );
      await addEvent(
        'hidden',
        status: EventStatus.unpublished,
        startAt: DateTime.utc(2026, 12, 22),
      );

      final feed = await events.watchFeed().first;
      expect(feed.map((e) => e.id), ['soon', 'later']);
    });

    test('feed filters by category, word and date range', () async {
      await addEvent(
        'talk',
        status: EventStatus.approved,
        startAt: DateTime.utc(2026, 12, 20),
        title: 'Tech Talk',
      );
      await addEvent(
        'match',
        status: EventStatus.approved,
        startAt: DateTime.utc(2026, 12, 21),
        title: 'Football Match',
        categoryId: 'sports',
      );
      await addEvent(
        'far',
        status: EventStatus.approved,
        startAt: DateTime.utc(2027, 3, 1),
        title: 'Tech Fair',
      );

      expect(
        (await events.watchFeed(categoryId: 'sports').first).map((e) => e.id),
        ['match'],
      );
      expect((await events.watchFeed(word: 'TECH').first).map((e) => e.id), [
        'talk',
        'far',
      ]);
      expect(
        (await events.watchFeed(until: DateTime.utc(2027)).first).map(
          (e) => e.id,
        ),
        ['talk', 'match'],
      );
      // Every search word must match, and word + category work together.
      expect(
        (await events.watchFeed(word: 'tech fair').first).map((e) => e.id),
        ['far'],
      );
      expect(
        (await events.watchFeed(word: 'tech', categoryId: 'sports').first),
        isEmpty,
      );
    });

    test(
      'my submissions are newest first; queue is oldest pending first',
      () async {
        await addEvent(
          'old',
          status: EventStatus.pending,
          startAt: DateTime.utc(2027),
          createdAt: DateTime.utc(2026, 12, 1),
        );
        await addEvent(
          'new',
          status: EventStatus.pending,
          startAt: DateTime.utc(2027),
          createdAt: DateTime.utc(2026, 12, 10),
        );
        await addEvent(
          'done',
          status: EventStatus.approved,
          startAt: DateTime.utc(2027),
          createdAt: DateTime.utc(2026, 12, 5),
        );
        await addEvent(
          'other',
          status: EventStatus.pending,
          startAt: DateTime.utc(2027),
          createdAt: DateTime.utc(2026, 12, 3),
          submittedBy: 'someone-else',
        );

        expect(
          (await events.watchMySubmissions('stu').first).map((e) => e.id),
          ['new', 'done', 'old'],
        );
        expect((await events.watchReviewQueue().first).map((e) => e.id), [
          'old',
          'other',
          'new',
        ]);
      },
    );

    test('getEvent returns null for a missing event', () async {
      expect(await events.getEvent('nope'), isNull);
    });
  });
}
