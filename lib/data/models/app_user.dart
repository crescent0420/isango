import 'user_role.dart';

/// A document in `users/{uid}`. The document id is the Firebase Auth uid.
class AppUser {
  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
    required this.remindersOn,
    required this.pendingCount,
    required this.createdAt,
    required this.updatedAt,
  });

  /// The most Pending submissions one user may have (requirement U4).
  static const maxPending = 5;

  final String uid;
  final String fullName;
  final String email;
  final UserRole role;
  final bool remindersOn;
  final int pendingCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isAdmin => role == UserRole.admin;
  bool get canSubmitMore => pendingCount < maxPending;

  /// The document a new account starts with: always a student,
  /// reminders on, no pending submissions.
  factory AppUser.newStudent({
    required String uid,
    required String fullName,
    required String email,
    required DateTime now,
  }) {
    return AppUser(
      uid: uid,
      fullName: fullName.trim(),
      email: email.trim().toLowerCase(),
      role: UserRole.student,
      remindersOn: true,
      pendingCount: 0,
      createdAt: now,
      updatedAt: now,
    );
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      fullName: map['fullName'] as String,
      email: map['email'] as String,
      role: UserRole.fromValue(map['role'] as String),
      remindersOn: map['remindersOn'] as bool,
      pendingCount: map['pendingCount'] as int,
      createdAt: map['createdAt'] as DateTime,
      updatedAt: map['updatedAt'] as DateTime,
    );
  }

  /// Field values as stored. Dates stay [DateTime] here; the Firestore
  /// layer (Step 4) converts them to Firestore timestamps.
  Map<String, dynamic> toMap() => {
    'fullName': fullName,
    'email': email,
    'role': role.value,
    'remindersOn': remindersOn,
    'pendingCount': pendingCount,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };
}
