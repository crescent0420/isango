import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/data/models/app_user.dart';
import 'package:isango_app/data/models/campus.dart';
import 'package:isango_app/data/models/category.dart';
import 'package:isango_app/data/models/email_rule.dart';
import 'package:isango_app/data/models/saved_event.dart';
import 'package:isango_app/data/models/user_role.dart';

void main() {
  final now = DateTime.utc(2026, 12, 17, 18);

  group('AppUser', () {
    test('a new account is always a student with reminders on', () {
      final user = AppUser.newStudent(
        uid: 'u1',
        fullName: '  Student One ',
        email: 'Student@STUD.UR.AC.RW',
        now: now,
      );
      expect(user.role, UserRole.student);
      expect(user.isAdmin, isFalse);
      expect(user.remindersOn, isTrue);
      expect(user.pendingCount, 0);
      expect(user.fullName, 'Student One');
      expect(user.counterEventId, isNull);
      expect(user.toMap().containsKey('counterEventId'), isFalse);
      expect(user.email, 'student@stud.ur.ac.rw');
    });

    test('round-trips through toMap and fromMap', () {
      final user = AppUser.newStudent(
        uid: 'u1',
        fullName: 'A B',
        email: 'a@ur.ac.rw',
        now: now,
      );
      expect(AppUser.fromMap('u1', user.toMap()).toMap(), user.toMap());
    });

    test('can submit while under 5 pending', () {
      AppUser withPending(int n) => AppUser.fromMap('u1', {
        ...AppUser.newStudent(
          uid: 'u1',
          fullName: 'A B',
          email: 'a@ur.ac.rw',
          now: now,
        ).toMap(),
        'pendingCount': n,
      });
      expect(withPending(4).canSubmitMore, isTrue);
      expect(withPending(5).canSubmitMore, isFalse);
    });
  });

  group('email rule', () {
    test('accepts ur.ac.rw and its subdomains', () {
      expect(isUrEmail('a.b@ur.ac.rw'), isTrue);
      expect(isUrEmail('x@stud.ur.ac.rw'), isTrue);
      expect(isUrEmail(' X@CST.UR.AC.RW '), isTrue);
    });

    test('rejects look-alikes and other domains', () {
      expect(isUrEmail('a@gmail.com'), isFalse);
      expect(isUrEmail('a@fakeur.ac.rw'), isFalse);
      expect(isUrEmail('a@ur.ac.rw.evil.com'), isFalse);
      expect(isUrEmail('ur.ac.rw'), isFalse);
    });

    test('the allow-list lets one demo account in', () {
      expect(isAllowedEmail('demo@gmail.com'), isFalse);
      expect(
        isAllowedEmail('Demo@Gmail.com', allowList: ['demo@gmail.com']),
        isTrue,
      );
    });
  });

  test('category, campus and saved event round-trip', () {
    const category = Category(
      id: 'tech',
      name: 'Tech',
      iconKey: 'tech',
      active: true,
      sortOrder: 5,
    );
    expect(
      Category.fromMap('tech', category.toMap()).toMap(),
      category.toMap(),
    );

    const campus = Campus(id: 'huye', name: 'Huye', active: true, sortOrder: 4);
    expect(Campus.fromMap('huye', campus.toMap()).toMap(), campus.toMap());

    final saved = SavedEvent(
      eventId: 'e1',
      eventTitle: 'Career fair',
      eventStartAt: DateTime.utc(2027, 1, 20),
      savedAt: now,
    );
    expect(SavedEvent.fromMap('e1', saved.toMap()).toMap(), saved.toMap());
    expect(saved.isPast(DateTime.utc(2027, 2, 1)), isTrue);
  });
}
