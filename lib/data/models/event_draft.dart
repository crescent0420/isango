import 'event_rules.dart';

/// What the Submit form collects (U1). Checked with [EventRules] before
/// it is sent; the security rules check the same limits again.
class EventDraft {
  const EventDraft({
    required this.title,
    required this.description,
    required this.categoryId,
    required this.campusId,
    required this.venue,
    required this.startAt,
    required this.endAt,
    required this.organizerName,
    this.registrationUrl,
    this.posterUrl,
  });

  final String title;
  final String description;
  final String categoryId;
  final String campusId;
  final String venue;
  final DateTime startAt;
  final DateTime endAt;
  final String organizerName;
  final String? registrationUrl;
  final String? posterUrl;

  /// All problems with this draft, empty when it can be submitted.
  List<String> problems(DateTime now) => [
    EventRules.title(title),
    EventRules.description(description),
    EventRules.venue(venue),
    EventRules.organizerName(organizerName),
    EventRules.registrationUrl(registrationUrl),
    EventRules.posterUrl(posterUrl),
    EventRules.times(startAt, endAt, now),
    if (categoryId.isEmpty) 'Pick a category',
    if (campusId.isEmpty) 'Pick a campus',
  ].whereType<String>().toList();

  /// The cleaned link: null when empty.
  String? get cleanUrl => _clean(registrationUrl);

  /// The cleaned poster link: null when empty.
  String? get cleanPosterUrl => _clean(posterUrl);

  static String? _clean(String? value) {
    final url = value?.trim() ?? '';
    return url.isEmpty ? null : url;
  }
}
