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

/// After reading: Timestamp -> DateTime (UTC).
Map<String, dynamic> fromFirestore(Map<String, dynamic> map) => {
  for (final entry in map.entries)
    entry.key: entry.value is Timestamp
        ? (entry.value as Timestamp).toDate().toUtc()
        : entry.value,
};
