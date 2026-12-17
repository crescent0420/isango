import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/utils/kigali_time.dart';
import '../data/models/saved_event.dart';

/// How long before an event its reminder appears (requirement S2).
const reminderLead = Duration(hours: 1);

/// Android limits how many alarms one app may hold, so only the soonest
/// saved events get a reminder.
const maxReminders = 50;

/// One reminder the phone should show.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.eventId,
    required this.title,
    required this.body,
    required this.at,
  });

  /// Notification id: a number made from the event id, so the same event
  /// always gets the same id (and saving twice never makes two reminders).
  final int id;
  final String eventId;
  final String title;
  final String body;

  /// When to show it (UTC).
  final DateTime at;
}

/// Which reminders to set, given the saved events. Pure logic, no plugin,
/// so it is easy to test.
List<PlannedReminder> planReminders(
  List<SavedEvent> saved, {
  required DateTime now,
  required bool remindersOn,
}) {
  if (!remindersOn) return const [];
  final upcoming =
      saved
          .where((s) => s.eventStartAt.subtract(reminderLead).isAfter(now))
          .toList()
        ..sort((a, b) => a.eventStartAt.compareTo(b.eventStartAt));
  return [
    for (final s in upcoming.take(maxReminders))
      PlannedReminder(
        id: notificationIdFor(s.eventId),
        eventId: s.eventId,
        title: s.eventTitle,
        body:
            'Starts in 1 hour, at ${formatTime(s.eventStartAt)} (Kigali time).',
        at: s.eventStartAt.subtract(reminderLead),
      ),
  ];
}

/// A stable 31-bit number for an event id (FNV-1a). Dart's own
/// `String.hashCode` can change between app runs, so it can't be used to
/// find a reminder again later.
int notificationIdFor(String eventId) {
  var hash = 0x811c9dc5;
  for (final unit in eventId.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}

/// Shows reminders on the phone. Tests and the web use [NoReminders].
abstract class Reminders {
  /// Asks the user once for permission to show notifications.
  /// Returns false if they said no.
  Future<bool> requestPermission();

  /// Replaces every scheduled reminder with [planned].
  Future<void> replaceAll(List<PlannedReminder> planned);
}

/// Does nothing: used on the web (no reminders there, requirement S2) and
/// in tests.
class NoReminders implements Reminders {
  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> replaceAll(List<PlannedReminder> planned) async {}
}

/// Android and iPhone reminders with the flutter_local_notifications
/// package. The phone itself shows them; no server is involved.
class LocalReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'event_reminders',
      'Event reminders',
      channelDescription: 'A reminder 1 hour before events you saved',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is asked later, when the user first saves an event.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        false;
  }

  @override
  Future<void> replaceAll(List<PlannedReminder> planned) async {
    await _init();
    await _plugin.cancelAll();
    for (final r in planned) {
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        // Stored and scheduled in UTC; the phone shows it at the right
        // local moment.
        scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
        notificationDetails: _details,
        // "Inexact" needs no special alarm permission. Android may delay
        // it by a few minutes to save battery, which is fine for a
        // 1-hour reminder.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: r.eventId,
      );
    }
  }
}
