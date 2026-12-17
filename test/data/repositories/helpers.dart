import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:isango_app/data/models/event_draft.dart';

/// "Now" for every repository test: 17 Dec 2026, 18:00 UTC.
final testNow = DateTime.utc(2026, 12, 17, 18);

DateTime clock() => testNow;

/// A draft that passes every rule in EventRules.
EventDraft goodDraft({String title = 'Tech Talk: AI and You'}) => EventDraft(
  title: title,
  description: 'An evening talk about AI tools for students.',
  categoryId: 'tech',
  campusId: 'nyarugenge',
  venue: 'Muhabura Hall',
  startAt: DateTime.utc(2027, 1, 20, 14),
  endAt: DateTime.utc(2027, 1, 20, 16),
  organizerName: 'UR Tech Club',
  registrationUrl: '  ',
);

/// Writes a student profile the way UserRepository.createProfile does.
Future<void> seedStudent(
  FakeFirebaseFirestore db,
  String uid, {
  int pendingCount = 0,
  String role = 'student',
}) => db.collection('users').doc(uid).set({
  'fullName': 'Student $uid',
  'email': '$uid@ur.ac.rw',
  'role': role,
  'remindersOn': true,
  'pendingCount': pendingCount,
  'createdAt': testNow,
  'updatedAt': testNow,
});
