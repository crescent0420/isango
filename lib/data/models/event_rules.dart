/// Field limits for events, shared by the submit form (Step 5) and mirrored
/// in `firestore.rules` (Step 3). Each check returns an error message, or
/// null when the value is fine.
class EventRules {
  const EventRules._();

  static const titleMin = 5, titleMax = 100;
  static const descriptionMin = 20, descriptionMax = 2000;
  static const venueMin = 2, venueMax = 120;
  static const organizerMin = 2, organizerMax = 80;
  static const urlMax = 300;
  static const rejectionReasonMin = 10, rejectionReasonMax = 300;

  static String? title(String value) =>
      _length(value, titleMin, titleMax, 'Title');

  static String? description(String value) =>
      _length(value, descriptionMin, descriptionMax, 'Description');

  static String? venue(String value) =>
      _length(value, venueMin, venueMax, 'Venue');

  static String? organizerName(String value) =>
      _length(value, organizerMin, organizerMax, 'Organizer name');

  /// Optional: empty is fine, otherwise it must be an https link.
  static String? registrationUrl(String? value) => _httpsLink(value);

  /// Optional poster image: the same rule as the registration link.
  /// (Uploading files needs Firebase Storage, which the free plan lacks,
  /// so a poster is a link to an image hosted elsewhere.)
  static String? posterUrl(String? value) => _httpsLink(value);

  static String? _httpsLink(String? value) {
    final url = value?.trim() ?? '';
    if (url.isEmpty) return null;
    if (url.length > urlMax) return 'Link must be at most $urlMax characters';
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'Link must start with https://';
    }
    return null;
  }

  /// A new event must start in the future and end after it starts.
  static String? times(DateTime startAt, DateTime endAt, DateTime now) {
    if (!startAt.isAfter(now)) return 'Start must be in the future';
    if (!endAt.isAfter(startAt)) return 'End must be after the start';
    return null;
  }

  static String? rejectionReason(String value) =>
      _length(value, rejectionReasonMin, rejectionReasonMax, 'Reason');

  static String? _length(String value, int min, int max, String label) {
    final length = value.trim().length;
    if (length < min) return '$label must be at least $min characters';
    if (length > max) return '$label must be at most $max characters';
    return null;
  }
}
