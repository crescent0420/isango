/// Where an event is in the review process.
///
/// The allowed moves are fixed (docs/requirements.md, rule 2):
/// pending -> approved | rejected | withdrawn, approved -> unpublished.
/// Nothing goes back to pending, and the other statuses are final.
enum EventStatus {
  pending,
  approved,
  rejected,
  withdrawn,
  unpublished;

  /// The value stored in Firestore, e.g. `'pending'`.
  String get value => name;

  static EventStatus fromValue(String value) {
    for (final status in EventStatus.values) {
      if (status.name == value) return status;
    }
    throw FormatException('Unknown event status: $value');
  }

  /// Whether an event may move from this status to [next].
  bool canMoveTo(EventStatus next) {
    switch (this) {
      case EventStatus.pending:
        return next == EventStatus.approved ||
            next == EventStatus.rejected ||
            next == EventStatus.withdrawn;
      case EventStatus.approved:
        return next == EventStatus.unpublished;
      case EventStatus.rejected:
      case EventStatus.withdrawn:
      case EventStatus.unpublished:
        return false;
    }
  }

  /// Only approved events are shown to guests and students.
  bool get isPublic => this == EventStatus.approved;
}
