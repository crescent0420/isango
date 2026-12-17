/// A signed-in user's role. Every new account is a [student];
/// [admin] is set by hand in the Firebase console, never from the app.
enum UserRole {
  student,
  admin;

  String get value => name;

  static UserRole fromValue(String value) {
    for (final role in UserRole.values) {
      if (role.name == value) return role;
    }
    throw FormatException('Unknown user role: $value');
  }
}
