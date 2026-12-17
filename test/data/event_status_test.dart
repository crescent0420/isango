import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/data/models/event_status.dart';

void main() {
  group('EventStatus transitions', () {
    const allowed = {
      (EventStatus.pending, EventStatus.approved),
      (EventStatus.pending, EventStatus.rejected),
      (EventStatus.pending, EventStatus.withdrawn),
      (EventStatus.approved, EventStatus.unpublished),
    };

    test('only the 4 drawn moves are allowed', () {
      for (final from in EventStatus.values) {
        for (final to in EventStatus.values) {
          expect(
            from.canMoveTo(to),
            allowed.contains((from, to)),
            reason: '$from -> $to',
          );
        }
      }
    });

    test('nothing returns to pending', () {
      for (final from in EventStatus.values) {
        expect(from.canMoveTo(EventStatus.pending), isFalse);
      }
    });

    test('only approved is public', () {
      expect(EventStatus.values.where((s) => s.isPublic), [
        EventStatus.approved,
      ]);
    });

    test('round-trips through its stored value', () {
      for (final status in EventStatus.values) {
        expect(EventStatus.fromValue(status.value), status);
      }
      expect(() => EventStatus.fromValue('deleted'), throwsFormatException);
    });
  });
}
