import 'package:firebase_auth/firebase_auth.dart';

/// A problem the UI can show as-is. Raw Firebase errors never reach the
/// screen (docs/api.md, section 4).
class DataFailure implements Exception {
  const DataFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'DataFailure($code): $message';

  /// Plain-English message for a Firebase Auth error.
  factory DataFailure.fromAuth(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return DataFailure(
          'We could not sign you in. Check your details and try again.',
          code: e.code,
        );
      case 'email-already-in-use':
        return DataFailure(
          'An account with this email already exists. Try signing in.',
          code: e.code,
        );
      case 'weak-password':
        return DataFailure(
          'Choose a stronger password (at least 8 characters).',
          code: e.code,
        );
      case 'too-many-requests':
        return DataFailure(
          'Too many attempts. Please wait a few minutes and try again.',
          code: e.code,
        );
      case 'network-request-failed':
        return DataFailure(
          'No connection. Check your internet and try again.',
          code: e.code,
        );
      default:
        return DataFailure(
          'Something went wrong. Please try again.',
          code: e.code,
        );
    }
  }

  /// Plain-English message for a Firestore error.
  factory DataFailure.fromFirestore(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return DataFailure(
          "You don't have permission to do that.",
          code: e.code,
        );
      case 'unavailable':
        return DataFailure(
          'No connection. Check your internet and try again.',
          code: e.code,
        );
      case 'not-found':
        return DataFailure('That item no longer exists.', code: e.code);
      default:
        return DataFailure(
          'Something went wrong. Please try again.',
          code: e.code,
        );
    }
  }
}

/// Runs [action] and turns Firebase errors into [DataFailure].
Future<T> guard<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on FirebaseAuthException catch (e) {
    throw DataFailure.fromAuth(e);
  } on FirebaseException catch (e) {
    throw DataFailure.fromFirestore(e);
  }
}
