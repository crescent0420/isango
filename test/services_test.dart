import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/data/models/saved_event.dart';
import 'package:isango_app/services/calendar.dart';
import 'package:isango_app/services/reminders.dart';

void main() {
  final now = DateTime.utc(2026, 12, 17, 18);
  SavedEvent saved(String id, DateTime start) => SavedEvent(
    eventId: id,
    eventTitle: 'Event $id',
    eventStartAt: start,
    savedAt: now,
  );

  group('planReminders', () {
    test('one reminder 1 hour before each upcoming event, soonest first', () {
      final plan = planReminders(
        [
          saved('later', DateTime.utc(2026, 12, 25, 12)),
          saved('soon', DateTime.utc(2026, 12, 18, 12)),
        ],
        now: now,
        remindersOn: true,
      );
      expect(plan.map((r) => r.eventId), ['soon', 'later']);
      expect(plan.first.at, DateTime.utc(2026, 12, 18, 11));
      // 12:00 UTC is 14:00 in Kigali.
      expect(plan.first.body, 'Starts in 1 hour, at 14:00 (Kigali time).');
    });

    test('skips past events and ones starting within the hour', () {
      final plan = planReminders(
        [
          saved('past', DateTime.utc(2026, 12, 1)),
          saved('in30min', now.add(const Duration(minutes: 30))),
          saved('in2h', now.add(const Duration(hours: 2))),
        ],
        now: now,
        remindersOn: true,
      );
      expect(plan.map((r) => r.eventId), ['in2h']);
    });

    test('nothing when reminders are off', () {
      expect(
        planReminders(
          [saved('a', DateTime.utc(2027))],
          now: now,
          remindersOn: false,
        ),
        isEmpty,
      );
    });

    test('keeps at most $maxReminders reminders', () {
      final many = [
        for (var i = 0; i < 60; i++)
          saved('e$i', DateTime.utc(2027, 1, 1).add(Duration(days: i))),
      ];
      final plan = planReminders(many, now: now, remindersOn: true);
      expect(plan, hasLength(maxReminders));
      expect(plan.last.eventId, 'e49');
    });
  });

  test('notification ids are stable and fit in 31 bits', () {
    expect(notificationIdFor('abc'), notificationIdFor('abc'));
    expect(notificationIdFor('abc'), isNot(notificationIdFor('abd')));
    // Known FNV-1a value, so the id never changes between app versions.
    expect(notificationIdFor('a'), 0xe40c292c & 0x7fffffff);
    expect(notificationIdFor('x' * 500), lessThan(1 << 31));
  });

  test('Google Calendar link carries the event in UTC', () {
    final url = googleCalendarUrl(
      CalendarEntry(
        title: 'Tech Talk',
        description: 'About AI',
        location: 'Hall, Huye campus',
        startAt: DateTime.utc(2027, 1, 20, 12),
        endAt: DateTime.utc(2027, 1, 20, 14),
      ),
    );
    expect(url.host, 'calendar.google.com');
    expect(url.queryParameters['action'], 'TEMPLATE');
    expect(url.queryParameters['text'], 'Tech Talk');
    expect(url.queryParameters['dates'], '20270120T120000Z/20270120T140000Z');
    expect(url.queryParameters['ctz'], 'Africa/Kigali');
  });
}
