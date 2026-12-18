/// Named routes. The four tabs (Home, Saved, Submit, Settings, and Review
/// for admins) live inside the main shell at [home].
class AppRoutes {
  static const home = '/';
  static const login = '/login';
  static const signUp = '/signup';
  static const verifyEmail = '/verify-email';

  /// Argument: the event id (String).
  static const eventDetail = '/event';

  /// Argument: the Pending event to edit, or nothing for a new one.
  static const eventForm = '/event-form';

  /// Admin: add, rename and hide categories (R5).
  static const categories = '/categories';
}
