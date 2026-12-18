import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

import '../data/models/campus.dart';
import '../data/models/category.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/repositories/event_repository.dart';
import '../data/repositories/saved_repository.dart';
import '../data/repositories/user_repository.dart';
import 'calendar.dart';
import 'reminder_sync.dart';
import 'reminders.dart';
import 'session.dart';

/// Everything the screens need from Firebase, created once in `main.dart`.
/// Tests create it with a fake Firestore and a mock Auth instead.
class AppServices {
  AppServices({
    required FirebaseAuth firebaseAuth,
    required FirebaseFirestore firestore,
    DateTime Function()? clock,
    Reminders? reminders,
    CalendarService? calendar,
  }) : now = clock ?? DateTime.now,
       reminders = reminders ?? NoReminders(),
       calendar = calendar ?? DeviceCalendar(),
       users = UserRepository(firestore),
       events = EventRepository(firestore, clock: clock),
       saved = SavedRepository(firestore),
       catalogRepository = CatalogRepository(firestore) {
    auth = AuthRepository(firebaseAuth, users);
    session = Session(firebaseAuth, users);
    reminderSync = ReminderSync(
      session: session,
      saved: saved,
      reminders: this.reminders,
      now: now,
    );
  }

  final DateTime Function() now;
  final UserRepository users;
  final EventRepository events;
  final SavedRepository saved;
  final CatalogRepository catalogRepository;
  late final AuthRepository auth;
  late final Session session;

  /// Phone reminders 1 hour before saved events (S2).
  final Reminders reminders;
  late final ReminderSync reminderSync;

  /// "Add to calendar" (phone calendar app, or Google Calendar on the web).
  final CalendarService calendar;

  Future<Catalog>? _catalog;

  /// Goes up each time the catalog changes; screens showing categories
  /// listen to it (see CatalogBuilder) and load them again.
  final catalogVersion = ValueNotifier<int>(0);

  /// Forget the loaded catalog after an admin changes a category, so open
  /// screens (feed filters, submit form) show the change.
  void refreshCatalog() {
    _catalog = null;
    catalogVersion.value++;
  }

  /// Categories and campuses, loaded once. A failed load is retried on the
  /// next call.
  Future<Catalog> catalog() {
    return _catalog ??= () async {
      try {
        final results = await Future.wait([
          catalogRepository.categories(),
          catalogRepository.campuses(),
        ]);
        return Catalog(
          categories: results[0] as List<Category>,
          campuses: results[1] as List<Campus>,
        );
      } catch (_) {
        _catalog = null;
        rethrow;
      }
    }();
  }
}

/// Categories and campuses with quick lookups by id.
class Catalog {
  Catalog({required this.categories, required this.campuses});

  final List<Category> categories;
  final List<Campus> campuses;

  List<Category> get activeCategories =>
      categories.where((c) => c.active).toList();
  List<Campus> get activeCampuses => campuses.where((c) => c.active).toList();

  String categoryName(String id) => categories
      .firstWhere(
        (c) => c.id == id,
        orElse: () => Category(
          id: id,
          name: id,
          iconKey: id,
          active: false,
          sortOrder: 0,
        ),
      )
      .name;

  String campusName(String id) => campuses
      .firstWhere(
        (c) => c.id == id,
        orElse: () => Campus(id: id, name: id, active: false, sortOrder: 0),
      )
      .name;

  String iconKeyOf(String categoryId) => categories
      .firstWhere(
        (c) => c.id == categoryId,
        orElse: () => Category(
          id: categoryId,
          name: categoryId,
          iconKey: categoryId,
          active: false,
          sortOrder: 0,
        ),
      )
      .iconKey;
}

/// Puts [AppServices] above every screen. Widgets that read
/// `context.session` rebuild when the user signs in or out.
class AppScope extends InheritedNotifier<Session> {
  AppScope({super.key, required this.services, required super.child})
    : super(notifier: services.session);

  final AppServices services;

  static AppServices? maybeServicesOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()?.services;
}

extension AppScopeContext on BuildContext {
  /// The repositories. Reading them does not rebuild the widget.
  AppServices get services => AppScope.maybeServicesOf(this)!;

  /// The current user. Reading it rebuilds the widget when it changes.
  Session get session =>
      dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
