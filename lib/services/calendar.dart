import 'package:add_2_calendar/add_2_calendar.dart' as cal;
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/models/event.dart';

/// What goes into the calendar entry.
class CalendarEntry {
  const CalendarEntry({
    required this.title,
    required this.description,
    required this.location,
    required this.startAt,
    required this.endAt,
    this.url,
  });

  factory CalendarEntry.fromEvent(Event event, {required String campusName}) =>
      CalendarEntry(
        title: event.title,
        description: [
          event.description,
          'Organizer: ${event.organizerName}',
          if (event.registrationUrl != null)
            'Registration: ${event.registrationUrl}',
        ].join('\n\n'),
        location: '${event.venue}, $campusName campus, University of Rwanda',
        startAt: event.startAt,
        endAt: event.endAt,
        url: event.registrationUrl,
      );

  final String title;
  final String description;
  final String location;
  final DateTime startAt;
  final DateTime endAt;
  final String? url;
}

/// A Google Calendar "add event" link with everything filled in (used on
/// the web, where there is no calendar app to open).
Uri googleCalendarUrl(CalendarEntry entry) {
  String stamp(DateTime t) {
    final u = t.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${u.year}${two(u.month)}${two(u.day)}'
        'T${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
  }

  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': entry.title,
    'dates': '${stamp(entry.startAt)}/${stamp(entry.endAt)}',
    'details': entry.description,
    'location': entry.location,
    'ctz': 'Africa/Kigali',
  });
}

/// Adds an event to the user's calendar. Tests use a fake.
abstract class CalendarService {
  /// Opens the calendar with the event filled in; the user saves it there.
  Future<bool> add(CalendarEntry entry);
}

/// Android and iPhone: the phone's own calendar app (add_2_calendar).
/// Web: Google Calendar in a new tab.
class DeviceCalendar implements CalendarService {
  @override
  Future<bool> add(CalendarEntry entry) {
    if (kIsWeb) {
      return launchUrl(googleCalendarUrl(entry), webOnlyWindowName: '_blank');
    }
    return cal.Add2Calendar.addEvent2Cal(
      cal.Event(
        title: entry.title,
        description: entry.description,
        location: entry.location,
        startDate: entry.startAt,
        endDate: entry.endAt,
        timeZone: 'Africa/Kigali',
        iosParams: cal.IOSParams(url: entry.url),
      ),
    );
  }
}
