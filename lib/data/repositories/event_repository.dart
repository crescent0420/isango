import 'package:cloud_firestore/cloud_firestore.dart';

import '../data_failure.dart';
import '../firestore_convert.dart';
import '../models/app_user.dart';
import '../models/event.dart';
import '../models/event_draft.dart';
import '../models/event_rules.dart';
import '../models/event_status.dart';

/// Every event read and write in docs/api.md (operations 4, 5, 7-14).
/// The batch shapes match rules-tests/rules.test.js exactly.
class EventRepository {
  EventRepository(this._db, {DateTime Function()? clock})
    : _now = clock ?? DateTime.now;

  final FirebaseFirestore _db;
  final DateTime Function() _now;

  CollectionReference<Map<String, dynamic>> get _events =>
      _db.collection('events');

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);

  Event _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Event.fromMap(doc.id, fromFirestore(doc.data()!));

  // ---------- reading ----------

  /// Operation 4 (E1-E3): upcoming approved events, soonest first.
  /// [until] limits the date range ("Today", "This week"); [word] searches
  /// the title.
  ///
  /// Firestore allows one `array-contains` per query, and we have no index
  /// for category + word together. So the first search word goes to
  /// Firestore, and any other words (and the category, when searching) are
  /// checked here on the phone.
  Stream<List<Event>> watchFeed({
    String? categoryId,
    String? word,
    DateTime? until,
  }) {
    final searchWords = word == null ? const <String>[] : titleWordsOf(word);
    Query<Map<String, dynamic>> query = _events
        .where('status', isEqualTo: EventStatus.approved.value)
        .where('startAt', isGreaterThanOrEqualTo: Timestamp.fromDate(_now()));
    if (until != null) {
      query = query.where('startAt', isLessThan: Timestamp.fromDate(until));
    }
    if (searchWords.isNotEmpty) {
      query = query.where('titleWords', arrayContains: searchWords.first);
    } else if (categoryId != null) {
      query = query.where('categoryId', isEqualTo: categoryId);
    }
    return query.orderBy('startAt').limit(100).snapshots().map((snap) {
      final events = snap.docs.map(_fromDoc);
      return events.where((event) {
        if (categoryId != null && event.categoryId != categoryId) return false;
        final words = titleWordsOf(event.title);
        return searchWords.every(words.contains);
      }).toList();
    });
  }

  /// Operation 5 (E4).
  Future<Event?> getEvent(String id) => guard(() async {
    final doc = await _events.doc(id).get();
    return doc.exists ? _fromDoc(doc) : null;
  });

  /// Operation 8 (U2): the author's own submissions, newest first.
  Stream<List<Event>> watchMySubmissions(String uid) => _events
      .where('submittedBy', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(_fromDoc).toList());

  /// Operation 11 (R1): the review queue, oldest first.
  Stream<List<Event>> watchReviewQueue() => _events
      .where('status', isEqualTo: EventStatus.pending.value)
      .orderBy('createdAt')
      .snapshots()
      .map((snap) => snap.docs.map(_fromDoc).toList());

  // ---------- student writes ----------

  /// Operation 7 (U1, U4): the event and the author's counter in one batch.
  /// Returns the new event's id.
  Future<String> submit(AppUser author, EventDraft draft) async {
    _check(draft.problems(_now()));
    if (!author.canSubmitMore) {
      throw const DataFailure(
        'You already have 5 events waiting for review. '
        'Wait for a decision or withdraw one.',
        code: 'too-many-pending',
      );
    }
    final ref = _events.doc();
    final batch = _db.batch()
      ..set(ref, {
        ..._draftFields(draft),
        'status': EventStatus.pending.value,
        'submittedBy': author.uid,
        'submitterName': author.fullName,
        'reviewedBy': null,
        'reviewedAt': null,
        'rejectionReason': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      })
      ..update(_user(author.uid), _counter(1, ref.id));
    await guard(batch.commit);
    return ref.id;
  }

  /// Operation 9 (U3): change a Pending submission.
  Future<void> editPending(String eventId, EventDraft draft) async {
    _check(draft.problems(_now()));
    return guard(
      () => _events.doc(eventId).update({
        ..._draftFields(draft),
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  /// Operation 10 (U3): withdraw a Pending submission.
  Future<void> withdraw(Event event) =>
      _leavePending(event, {'status': EventStatus.withdrawn.value});

  // ---------- admin writes ----------

  /// Operation 12 (R2).
  Future<void> approve(Event event, {required String adminUid}) =>
      _leavePending(event, {
        'status': EventStatus.approved.value,
        'reviewedBy': adminUid,
        'reviewedAt': FieldValue.serverTimestamp(),
      });

  /// Operation 13 (R3): a reason of 10 to 300 characters is required.
  Future<void> reject(
    Event event, {
    required String adminUid,
    required String reason,
  }) async {
    _check([EventRules.rejectionReason(reason)].whereType<String>().toList());
    return _leavePending(event, {
      'status': EventStatus.rejected.value,
      'reviewedBy': adminUid,
      'reviewedAt': FieldValue.serverTimestamp(),
      'rejectionReason': reason.trim(),
    });
  }

  /// Operation 14 (R4).
  Future<void> unpublish(Event event, {required String adminUid}) async {
    _checkMove(event.status, EventStatus.unpublished);
    return guard(
      () => _events.doc(event.id).update({
        'status': EventStatus.unpublished.value,
        'reviewedBy': adminUid,
        'reviewedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  // ---------- helpers ----------

  Future<void> _leavePending(Event event, Map<String, dynamic> changes) async {
    _checkMove(
      event.status,
      EventStatus.fromValue(changes['status'] as String),
    );
    final batch = _db.batch()
      ..update(_events.doc(event.id), {
        ...changes,
        'updatedAt': FieldValue.serverTimestamp(),
      })
      ..update(_user(event.submittedBy), _counter(-1, event.id));
    return guard(batch.commit);
  }

  Map<String, dynamic> _counter(int step, String eventId) => {
    'pendingCount': FieldValue.increment(step),
    'counterEventId': eventId,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  Map<String, dynamic> _draftFields(EventDraft draft) => toFirestore({
    'title': draft.title.trim(),
    'titleWords': titleWordsOf(draft.title),
    'description': draft.description.trim(),
    'categoryId': draft.categoryId,
    'campusId': draft.campusId,
    'venue': draft.venue.trim(),
    'startAt': draft.startAt.toUtc(),
    'endAt': draft.endAt.toUtc(),
    'organizerName': draft.organizerName.trim(),
    'registrationUrl': draft.cleanUrl,
    'posterUrl': draft.cleanPosterUrl,
  });

  void _check(List<String> problems) {
    if (problems.isNotEmpty) {
      throw DataFailure(problems.first, code: 'invalid-event');
    }
  }

  void _checkMove(EventStatus from, EventStatus to) {
    if (!from.canMoveTo(to)) {
      throw DataFailure(
        'This event is ${from.value} and can no longer be changed.',
        code: 'bad-status-move',
      );
    }
  }
}
