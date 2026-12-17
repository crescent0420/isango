/// A document in `users/{uid}/savedEvents/{eventId}`.
///
/// The document id is the event's id, so an event can only be saved once.
/// [eventTitle] and [eventStartAt] are copied from the event so the Saved
/// tab can list and sort without reading every event.
class SavedEvent {
  const SavedEvent({
    required this.eventId,
    required this.eventTitle,
    required this.eventStartAt,
    required this.savedAt,
  });

  final String eventId;
  final String eventTitle;
  final DateTime eventStartAt;
  final DateTime savedAt;

  bool isPast(DateTime now) => eventStartAt.isBefore(now);

  factory SavedEvent.fromMap(String eventId, Map<String, dynamic> map) {
    return SavedEvent(
      eventId: eventId,
      eventTitle: map['eventTitle'] as String,
      eventStartAt: map['eventStartAt'] as DateTime,
      savedAt: map['savedAt'] as DateTime,
    );
  }

  Map<String, dynamic> toMap() => {
    'eventTitle': eventTitle,
    'eventStartAt': eventStartAt,
    'savedAt': savedAt,
  };
}
