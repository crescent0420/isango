import 'package:cloud_firestore/cloud_firestore.dart';

import '../data_failure.dart';
import '../firestore_convert.dart';
import '../models/event.dart';
import '../models/saved_event.dart';

/// A user's saved events (docs/api.md operations 15-16, requirement S1).
class SavedRepository {
  SavedRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _saved(String uid) =>
      _db.collection('users').doc(uid).collection('savedEvents');

  /// Saves an approved event, copying its title and start time exactly.
  Future<void> save(String uid, Event event) => guard(
    () => _saved(uid).doc(event.id).set({
      ...toFirestore({
        'eventTitle': event.title,
        'eventStartAt': event.startAt,
      }),
      'savedAt': FieldValue.serverTimestamp(),
    }),
  );

  Future<void> unsave(String uid, String eventId) =>
      guard(() => _saved(uid).doc(eventId).delete());

  /// Saved events, soonest first (the Saved tab puts past ones last).
  Stream<List<SavedEvent>> watchSaved(String uid) => _saved(uid)
      .orderBy('eventStartAt')
      .snapshots()
      .map(
        (snap) => [
          for (final doc in snap.docs)
            SavedEvent.fromMap(doc.id, fromFirestore(doc.data())),
        ],
      );

  Stream<bool> watchIsSaved(String uid, String eventId) =>
      _saved(uid).doc(eventId).snapshots().map((snap) => snap.exists);
}
