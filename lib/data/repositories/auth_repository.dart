import 'package:firebase_auth/firebase_auth.dart';

import '../data_failure.dart';
import '../models/email_rule.dart';
import 'user_repository.dart';

/// Sign-up, sign-in and email verification (A1-A6).
class AuthRepository {
  AuthRepository(this._auth, this._users);

  final FirebaseAuth _auth;
  final UserRepository _users;

  /// Minimum password length (requirement A1).
  static const minPasswordLength = 8;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// A1: create the account, its profile, and send the verification email.
  /// Only UR addresses can sign up in the app (decision Q1); the demo
  /// account is created by an admin in the Firebase console.
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!isUrEmail(cleanEmail)) {
      throw const DataFailure(
        'Use your University of Rwanda email (ending in ur.ac.rw).',
        code: 'not-ur-email',
      );
    }
    if (password.length < minPasswordLength) {
      throw const DataFailure(
        'Choose a stronger password (at least 8 characters).',
        code: 'weak-password',
      );
    }
    await guard(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final user = credential.user!;
      await _users.createProfile(
        uid: user.uid,
        fullName: fullName,
        email: cleanEmail,
      );
      await user.updateDisplayName(fullName.trim());
      await user.sendEmailVerification();
    });
  }

  /// A3: sign in.
  Future<void> signIn({required String email, required String password}) {
    return guard(
      () => _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      ),
    );
  }

  /// A2: resend the verification email.
  Future<void> resendVerification() =>
      guard(() async => _auth.currentUser?.sendEmailVerification());

  /// A2: "I've verified" - reloads the user and refreshes the sign-in token
  /// so the security rules see `email_verified: true`.
  Future<bool> checkVerified() => guard(() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    final fresh = _auth.currentUser;
    if (fresh == null || !fresh.emailVerified) return false;
    await fresh.getIdToken(true);
    return true;
  });

  /// A4: password reset email.
  Future<void> sendPasswordReset(String email) =>
      guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  /// A6.
  Future<void> signOut() => guard(() => _auth.signOut());
}
