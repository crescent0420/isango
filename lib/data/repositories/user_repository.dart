import 'package:cloud_firestore/cloud_firestore.dart';

import '../data_failure.dart';
import '../firestore_convert.dart';
import '../models/app_user.dart';

/// Reads and writes `users/{uid}` (docs/api.md operations 1-3).
class UserRepository {
  UserRepository(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid);

  /// Operation 1: the profile every new account starts with.
  Future<void> createProfile({
    required String uid,
    required String fullName,
    required String email,
  }) {
    final user = AppUser.newStudent(
      uid: uid,
      fullName: fullName,
      email: email,
      now: DateTime.now(),
    );
    return guard(
      () => _doc(uid).set({
        ...user.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  /// Operation 2: the profile, live. Null until it exists.
  Stream<AppUser?> watchProfile(String uid) {
    return _doc(uid).snapshots().map((snap) {
      final data = snap.data();
      if (data == null) return null;
      return AppUser.fromMap(uid, fromFirestore(data));
    });
  }

  Future<AppUser?> getProfile(String uid) => guard(() async {
    final data = (await _doc(uid).get()).data();
    return data == null ? null : AppUser.fromMap(uid, fromFirestore(data));
  });

  /// Operation 3: rename and turn reminders on or off.
  Future<void> updateProfile(
    String uid, {
    String? fullName,
    bool? remindersOn,
  }) {
    return guard(
      () => _doc(uid).update({
        if (fullName != null) 'fullName': fullName.trim(),
        'remindersOn': ?remindersOn,
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }
}
