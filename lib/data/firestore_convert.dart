import 'package:cloud_firestore/cloud_firestore.dart';

/// The models in `lib/data/models/` use plain [DateTime]. Firestore stores
/// [Timestamp]. These two helpers convert the top-level fields of a document
/// in each direction, so the models stay free of Firebase.

/// Before writing: DateTime -> Timestamp. Other values (including
/// `FieldValue.serverTimestamp()`) pass through unchanged.
Map<String, dynamic> toFirestore(Map<String, dynamic> map) => {
  for (final entry in map.entries)
    entry.key: entry.value is DateTime
        ? Timestamp.fromDate(entry.value as DateTime)
        : entry.value,
};

/// Fields the app always writes with `FieldValue.serverTimestamp()`.
const _serverTimeFields = {'createdAt', 'updatedAt', 'savedAt'};

/// After reading: Timestamp -> DateTime (UTC).
///
/// Right after a write, Firestore shows the change at once from the phone's
/// cache, but a server timestamp has no value yet and reads as null. For
/// the fields above we use the phone's clock until the real value arrives
/// (Firestore calls this an "estimate"), so the models never see null.
Map<String, dynamic> fromFirestore(Map<String, dynamic> map) => {
  for (final entry in map.entries)
    entry.key: switch (entry.value) {
      final Timestamp t => t.toDate().toUtc(),
      null when _serverTimeFields.contains(entry.key) => DateTime.now().toUtc(),
      final other => other,
    },
};
