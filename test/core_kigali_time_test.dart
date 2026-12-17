import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/core/utils/kigali_time.dart';

void main() {
  test('shows UTC times on the Kigali clock (UTC+2)', () {
    final utc = DateTime.utc(2026, 12, 31, 23, 30);
    expect(formatDate(utc), 'Fri 1 Jan 2027');
    expect(formatTime(utc), '01:30');
  });

  test('a time picked in Kigali is stored as the right UTC moment', () {
    expect(fromKigali(2027, 1, 20, 14), DateTime.utc(2027, 1, 20, 12));
  });

  test('"Today" ends at Kigali midnight', () {
    expect(
      endOfKigaliDay(DateTime.utc(2026, 12, 17, 18)),
      DateTime.utc(2026, 12, 17, 22),
    );
  });

  test('ranges show one date, or both when they span days', () {
    final start = DateTime.utc(2027, 1, 20, 12);
    expect(
      formatRange(start, start.add(const Duration(hours: 2))),
      'Wed 20 Jan 2027, 14:00 - 16:00',
    );
    expect(
      formatRange(start, start.add(const Duration(days: 1))),
      'Wed 20 Jan 2027, 14:00 - Thu 21 Jan 2027, 14:00',
    );
  });
}
