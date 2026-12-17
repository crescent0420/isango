import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/data/data_failure.dart';
import 'package:isango_app/data/firestore_convert.dart';
import 'package:isango_app/data/models/campus.dart';
import 'package:isango_app/data/models/category.dart';
import 'package:isango_app/data/models/user_role.dart';
import 'package:isango_app/data/repositories/auth_repository.dart';
import 'package:isango_app/data/repositories/catalog_repository.dart';
import 'package:isango_app/data/repositories/event_repository.dart';
import 'package:isango_app/data/repositories/saved_repository.dart';
import 'package:isango_app/data/repositories/user_repository.dart';

import 'helpers.dart';

void main() {
  group('firestore_convert', () {
    test('DateTime goes out as Timestamp and comes back as UTC DateTime', () {
      final out = toFirestore({'at': testNow, 'name': 'x', 'n': 1});
      expect(out['at'], isA<Timestamp>());
      expect(out['name'], 'x');
      final back = fromFirestore(out);
      expect(back['at'], testNow);
      expect((back['at'] as DateTime).isUtc, isTrue);
    });

    test('a pending server timestamp reads as an estimate, not null', () {
      final back = fromFirestore({'createdAt': null, 'reviewedAt': null});
      expect(back['createdAt'], isA<DateTime>());
      expect(back['reviewedAt'], isNull, reason: 'may really be empty');
    });
  });

  group('DataFailure', () {
    test('auth codes become plain messages and keep the code', () {
      final f = DataFailure.fromAuth(
        FirebaseAuthException(code: 'invalid-credential'),
      );
      expect(f.code, 'invalid-credential');
      expect(f.message, contains('could not sign you in'));
    });

    test('guard turns a Firestore error into a DataFailure', () async {
      await expectLater(
        guard<void>(
          () => throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        ),
        throwsA(
          isA<DataFailure>()
              .having((f) => f.code, 'code', 'permission-denied')
              .having((f) => f.message, 'message', contains('permission')),
        ),
      );
    });

    test('unknown codes get a generic message', () {
      final f = DataFailure.fromFirestore(
        FirebaseException(plugin: 'x', code: 'weird'),
      );
      expect(f.message, 'Something went wrong. Please try again.');
    });
  });

  group('AuthRepository.signUp', () {
    late FakeFirebaseFirestore db;
    late MockFirebaseAuth auth;
    late AuthRepository repo;

    setUp(() {
      db = FakeFirebaseFirestore();
      auth = MockFirebaseAuth();
      repo = AuthRepository(auth, UserRepository(db));
    });

    test('creates the account and a student profile', () async {
      await repo.signUp(
        fullName: ' Aline Uwase ',
        email: 'Aline@Student.UR.ac.rw',
        password: 'longenough',
      );
      final user = auth.currentUser!;
      final profile = (await UserRepository(db).getProfile(user.uid))!;
      expect(profile.email, 'aline@student.ur.ac.rw');
      expect(profile.fullName, 'Aline Uwase');
      expect(profile.role, UserRole.student);
      expect(profile.pendingCount, 0);
    });

    test('refuses a non-UR email before creating anything', () async {
      await expectLater(
        repo.signUp(
          fullName: 'X Y',
          email: 'a@gmail.com',
          password: '12345678',
        ),
        throwsA(
          isA<DataFailure>().having((f) => f.code, 'code', 'not-ur-email'),
        ),
      );
      expect(auth.currentUser, isNull);
    });

    test('refuses a password under 8 characters', () async {
      await expectLater(
        repo.signUp(fullName: 'X Y', email: 'a@ur.ac.rw', password: '1234567'),
        throwsA(
          isA<DataFailure>().having((f) => f.code, 'code', 'weak-password'),
        ),
      );
      expect((await db.collection('users').get()).docs, isEmpty);
    });

    test('signOut clears the current user', () async {
      await repo.signUp(
        fullName: 'Aline Uwase',
        email: 'aline@ur.ac.rw',
        password: 'longenough',
      );
      await repo.signOut();
      expect(repo.currentUser, isNull);
    });
  });

  group('UserRepository.updateProfile', () {
    test('changes only the given fields', () async {
      final db = FakeFirebaseFirestore();
      await seedStudent(db, 'stu');
      final repo = UserRepository(db);
      await repo.updateProfile('stu', remindersOn: false);
      final p = (await repo.getProfile('stu'))!;
      expect(p.remindersOn, isFalse);
      expect(p.fullName, 'Student stu');
    });
  });

  group('SavedRepository', () {
    test('save copies title and start time; unsave removes it', () async {
      final db = FakeFirebaseFirestore();
      await seedStudent(db, 'stu');
      final users = UserRepository(db);
      final events = EventRepository(db, clock: clock);
      final saved = SavedRepository(db);

      final id = await events.submit(
        (await users.getProfile('stu'))!,
        goodDraft(),
      );
      final event = (await events.getEvent(id))!;

      await saved.save('stu', event);
      final list = await saved.watchSaved('stu').first;
      expect(list, hasLength(1));
      expect(list.single.eventTitle, event.title);
      expect(list.single.eventStartAt, event.startAt);
      expect(await saved.watchIsSaved('stu', id).first, isTrue);

      await saved.unsave('stu', id);
      expect(await saved.watchSaved('stu').first, isEmpty);
    });
  });

  group('CatalogRepository', () {
    test('sorts by sortOrder and can hide inactive items', () async {
      final db = FakeFirebaseFirestore();
      final repo = CatalogRepository(db);
      await repo.saveCategory(
        const Category(
          id: 'tech',
          name: 'Tech',
          iconKey: 'computer',
          active: true,
          sortOrder: 2,
        ),
      );
      await repo.saveCategory(
        const Category(
          id: 'academic',
          name: 'Academic',
          iconKey: 'school',
          active: true,
          sortOrder: 1,
        ),
      );
      await repo.saveCategory(
        const Category(
          id: 'old',
          name: 'Old',
          iconKey: 'archive',
          active: false,
          sortOrder: 0,
        ),
      );
      await repo.saveCampus(
        const Campus(id: 'huye', name: 'Huye', active: true, sortOrder: 4),
      );

      expect((await repo.categories()).map((c) => c.id), [
        'old',
        'academic',
        'tech',
      ]);
      expect((await repo.categories(activeOnly: true)).map((c) => c.id), [
        'academic',
        'tech',
      ]);
      expect((await repo.campuses()).single.name, 'Huye');
    });
  });
}
