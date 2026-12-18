import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/data/models/event.dart';
import 'package:isango_app/data/models/event_rules.dart';
import 'package:isango_app/data/models/event_status.dart';

void main() {
  final created = DateTime.utc(2026, 12, 17, 18);
  final event = Event(
    id: 'e1',
    title: 'Tech Talk: AI & You',
    description: 'An evening talk about AI tools for students.',
    categoryId: 'tech',
    campusId: 'nyarugenge',
    venue: 'Muhabura Hall',
    startAt: DateTime.utc(2027, 1, 20, 14),
    endAt: DateTime.utc(2027, 1, 20, 16),
    organizerName: 'UR Tech Club',
    registrationUrl: null,
    status: EventStatus.pending,
    submittedBy: 'uid-1',
    submitterName: 'Student One',
    reviewedBy: null,
    reviewedAt: null,
    rejectionReason: null,
    createdAt: created,
    updatedAt: created,
  );

  test('toMap and fromMap keep every field', () {
    final map = event.toMap();
    final back = Event.fromMap('e1', map);
    expect(back.toMap(), map);
    expect(map['status'], 'pending');
    expect(map['titleWords'], ['tech', 'talk', 'ai', 'you']);
  });

  group('titleWordsOf', () {
    test('lowercases, drops 1-letter words and repeats', () {
      expect(titleWordsOf('A Run, a RUN to Huye'), ['run', 'to', 'huye']);
    });
    test('keeps accented letters and numbers', () {
      expect(titleWordsOf('Fête 2027'), ['fête', '2027']);
    });
    test('stops at 20 words', () {
      final title = List.generate(30, (i) => 'w$i').join(' ');
      expect(titleWordsOf(title), hasLength(20));
    });
  });

  group('EventRules', () {
    final now = DateTime.utc(2026, 12, 17, 12);

    test('title length', () {
      expect(EventRules.title('Hey'), isNotNull);
      expect(EventRules.title('Career fair'), isNull);
      expect(EventRules.title('x' * 101), isNotNull);
    });

    test('description, venue and organizer lengths', () {
      expect(EventRules.description('Too short'), isNotNull);
      expect(EventRules.description('A long enough description.'), isNull);
      expect(EventRules.venue('A'), isNotNull);
      expect(EventRules.organizerName('UR Tech Club'), isNull);
    });

    test('registration link is optional but must be https', () {
      expect(EventRules.registrationUrl(null), isNull);
      expect(EventRules.registrationUrl('  '), isNull);
      expect(EventRules.registrationUrl('https://forms.example.com/x'), isNull);
      expect(EventRules.registrationUrl('http://example.com'), isNotNull);
      expect(EventRules.registrationUrl('not a link'), isNotNull);
      expect(
        EventRules.registrationUrl('https://e.com/${'x' * 300}'),
        isNotNull,
      );
    });

    test('poster link follows the same rule as the registration link', () {
      expect(EventRules.posterUrl(null), isNull);
      expect(EventRules.posterUrl(''), isNull);
      expect(EventRules.posterUrl('https://i.imgur.com/poster.jpg'), isNull);
      expect(EventRules.posterUrl('http://i.imgur.com/poster.jpg'), isNotNull);
      expect(EventRules.posterUrl('poster.jpg'), isNotNull);
    });

    test('start in the future, end after start', () {
      final start = now.add(const Duration(days: 1));
      expect(
        EventRules.times(start, start.add(const Duration(hours: 2)), now),
        isNull,
      );
      expect(
        EventRules.times(now, now.add(const Duration(hours: 1)), now),
        isNotNull,
      );
      expect(EventRules.times(start, start, now), isNotNull);
    });

    test('rejection reason needs 10 to 300 characters', () {
      expect(EventRules.rejectionReason('No'), isNotNull);
      expect(EventRules.rejectionReason('Date clashes with exams'), isNull);
      expect(EventRules.rejectionReason('x' * 301), isNotNull);
    });
  });
}
