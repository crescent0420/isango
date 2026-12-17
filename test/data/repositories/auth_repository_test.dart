import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/data/data_failure.dart';
import 'package:isango_app/data/repositories/auth_repository.dart';
import 'package:isango_app/data/repositories/user_repository.dart';

AuthRepository _repo(MockFirebaseAuth auth) =>
    AuthRepository(auth, UserRepository(FakeFirebaseFirestore()));

MockUser _user({bool verified = false}) => MockUser(
  uid: 'u1',
  email: 'aline@ur.ac.rw',
  displayName: 'Aline',
  isEmailVerified: verified,
);

/// Firebase Auth that refuses every sign-in and reset with [code].
class _FailingAuth extends MockFirebaseAuth {
  _FailingAuth(this.code);

  final String code;

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async => throw FirebaseAuthException(code: code);

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async => throw FirebaseAuthException(code: code);
}

void main() {
  group('AuthRepository sign-in and verification (A2-A4)', () {
    test('signIn signs the user in', () async {
      final auth = MockFirebaseAuth(mockUser: _user());
      await _repo(auth).signIn(email: ' Aline@UR.ac.rw ', password: 'x' * 8);
      expect(auth.currentUser?.uid, 'u1');
    });

    test('a wrong password becomes a plain message', () async {
      final auth = _FailingAuth('wrong-password');
      await expectLater(
        _repo(auth).signIn(email: 'aline@ur.ac.rw', password: 'nope1234'),
        throwsA(
          isA<DataFailure>().having(
            (f) => f.message,
            'message',
            'We could not sign you in. Check your details and try again.',
          ),
        ),
      );
    });

    test('checkVerified is false when nobody is signed in', () async {
      expect(await _repo(MockFirebaseAuth()).checkVerified(), isFalse);
    });

    test('checkVerified is false until the link is opened', () async {
      final auth = MockFirebaseAuth(signedIn: true, mockUser: _user());
      expect(await _repo(auth).checkVerified(), isFalse);
    });

    test('checkVerified is true once the email is verified', () async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: _user(verified: true),
      );
      expect(await _repo(auth).checkVerified(), isTrue);
    });

    test('resend and password reset complete without errors', () async {
      final auth = MockFirebaseAuth(signedIn: true, mockUser: _user());
      final repo = _repo(auth);
      await repo.resendVerification();
      await repo.sendPasswordReset(' aline@ur.ac.rw ');
    });

    test('a reset for a blocked address becomes a plain message', () async {
      final auth = _FailingAuth('too-many-requests');
      await expectLater(
        _repo(auth).sendPasswordReset('aline@ur.ac.rw'),
        throwsA(
          isA<DataFailure>().having((f) => f.code, 'code', 'too-many-requests'),
        ),
      );
    });
  });

  group('DataFailure messages (docs/api.md section 4)', () {
    const auth = {
      'invalid-credential': 'We could not sign you in.',
      'user-not-found': 'We could not sign you in.',
      'email-already-in-use': 'already exists',
      'weak-password': 'at least 8 characters',
      'too-many-requests': 'Too many attempts',
      'network-request-failed': 'No connection',
      'something-new': 'Something went wrong',
    };
    auth.forEach((code, text) {
      test('auth $code', () {
        final f = DataFailure.fromAuth(FirebaseAuthException(code: code));
        expect(f.code, code);
        expect(f.message, contains(text));
      });
    });

    const store = {
      'permission-denied': "don't have permission",
      'unavailable': 'No connection',
      'not-found': 'no longer exists',
      'aborted': 'Something went wrong',
    };
    store.forEach((code, text) {
      test('firestore $code', () {
        final f = DataFailure.fromFirestore(
          FirebaseException(plugin: 'cloud_firestore', code: code),
        );
        expect(f.message, contains(text));
        expect(f.toString(), contains(code));
      });
    });
  });
}
