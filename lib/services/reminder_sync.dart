import 'dart:async';

import '../data/models/saved_event.dart';
import '../data/repositories/saved_repository.dart';
import 'reminders.dart';
import 'session.dart';

/// Keeps the phone's reminders in step with the saved events.
///
/// Whenever the saved list or the Settings switch changes (on this phone
/// or another one), every reminder is replaced. Signing out removes them
/// all. This is simpler and safer than adding and removing one at a time.
class ReminderSync {
  ReminderSync({
    required Session session,
    required SavedRepository saved,
    required Reminders reminders,
    required DateTime Function() now,
  }) : _session = session,
       _saved = saved,
       _reminders = reminders,
       _now = now {
    _session.addListener(_onSession);
    _onSession();
  }

  final Session _session;
  final SavedRepository _saved;
  final Reminders _reminders;
  final DateTime Function() _now;

  StreamSubscription<List<SavedEvent>>? _sub;
  String? _uid;
  List<SavedEvent> _latest = const [];
  bool? _remindersOn;

  void _onSession() {
    final uid = _session.isMember ? _session.user!.uid : null;
    final on = _session.profile?.remindersOn ?? false;
    if (uid != _uid) {
      _uid = uid;
      _sub?.cancel();
      _latest = const [];
      if (uid == null) {
        _remindersOn = null;
        _apply();
        return;
      }
      _sub = _saved.watchSaved(uid).listen((list) {
        _latest = list;
        _apply();
      }, onError: (Object _) {});
    }
    if (on != _remindersOn) {
      _remindersOn = on;
      _apply();
    }
  }

  void _apply() {
    final planned = planReminders(
      _latest,
      now: _now(),
      remindersOn: _uid != null && (_remindersOn ?? false),
    );
    // A failure here (e.g. permission refused) must never break the app.
    unawaited(_reminders.replaceAll(planned).catchError((Object _) {}));
  }

  void dispose() {
    _session.removeListener(_onSession);
    _sub?.cancel();
  }
}
