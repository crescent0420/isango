import 'event_status.dart';

/// A document in `events/{id}` (Firestore creates the id).
class Event {
  const Event({
    required this.id,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.campusId,
    required this.venue,
    required this.startAt,
    required this.endAt,
    required this.organizerName,
    required this.registrationUrl,
    this.posterUrl,
    required this.status,
    required this.submittedBy,
    required this.submitterName,
    required this.reviewedBy,
    required this.reviewedAt,
    required this.rejectionReason,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final String categoryId;
  final String campusId;
  final String venue;
  final DateTime startAt;
  final DateTime endAt;
  final String organizerName;
  final String? registrationUrl;

  /// Link to a poster image (optional). Events made before posters
  /// existed have no such field, so it is read as null.
  final String? posterUrl;
  final EventStatus status;

  /// uid of the user who submitted the event.
  final String submittedBy;

  /// Copied from the submitter's profile so lists need no extra read.
  final String submitterName;

  /// uid of the admin who approved, rejected or unpublished it.
  final String? reviewedBy;
  final DateTime? reviewedAt;

  /// Required when [status] is rejected; shown to the author.
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Lowercase words of the title, stored so the app can search
  /// (Firestore can't search inside text). See [titleWordsOf].
  List<String> get titleWords => titleWordsOf(title);

  factory Event.fromMap(String id, Map<String, dynamic> map) {
    return Event(
      id: id,
      title: map['title'] as String,
      description: map['description'] as String,
      categoryId: map['categoryId'] as String,
      campusId: map['campusId'] as String,
      venue: map['venue'] as String,
      startAt: map['startAt'] as DateTime,
      endAt: map['endAt'] as DateTime,
      organizerName: map['organizerName'] as String,
      registrationUrl: map['registrationUrl'] as String?,
      posterUrl: map['posterUrl'] as String?,
      status: EventStatus.fromValue(map['status'] as String),
      submittedBy: map['submittedBy'] as String,
      submitterName: map['submitterName'] as String,
      reviewedBy: map['reviewedBy'] as String?,
      reviewedAt: map['reviewedAt'] as DateTime?,
      rejectionReason: map['rejectionReason'] as String?,
      createdAt: map['createdAt'] as DateTime,
      updatedAt: map['updatedAt'] as DateTime,
    );
  }

  /// Field values as stored. Dates stay [DateTime] here; the Firestore
  /// layer (Step 4) converts them to Firestore timestamps.
  Map<String, dynamic> toMap() => {
    'title': title,
    'titleWords': titleWords,
    'description': description,
    'categoryId': categoryId,
    'campusId': campusId,
    'venue': venue,
    'startAt': startAt,
    'endAt': endAt,
    'organizerName': organizerName,
    'registrationUrl': registrationUrl,
    'posterUrl': posterUrl,
    'status': status.value,
    'submittedBy': submittedBy,
    'submitterName': submitterName,
    'reviewedBy': reviewedBy,
    'reviewedAt': reviewedAt,
    'rejectionReason': rejectionReason,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };
}

/// Splits a title into unique lowercase words of 2+ letters, at most 20,
/// for `array-contains` search. "Tech Talk: AI & You" -> [tech, talk, ai, you].
List<String> titleWordsOf(String title) {
  final words = <String>[];
  for (final match in RegExp(
    r'[\p{L}\p{N}]+',
    unicode: true,
  ).allMatches(title.toLowerCase())) {
    final word = match.group(0)!;
    if (word.length >= 2 && !words.contains(word)) words.add(word);
    if (words.length == 20) break;
  }
  return words;
}
