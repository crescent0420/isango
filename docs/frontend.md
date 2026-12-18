# Isango: Frontend (Step 5)

How the screens are put together, and why. Requirement IDs (E1, U3, ...) refer to [requirements.md](requirements.md).

## 1. Navigation

```text
MainShell  (route "/", first screen for everyone)
 ├─ Home      feed, search, filters                 E1-E3, E5
 ├─ Saved     saved events, upcoming then past      S1
 ├─ Submit    "Submit a new event" + My submissions U1-U4
 ├─ Review    pending events (admins only)          R1-R3
 └─ Settings  profile, reminders, sign out, about,  P1, P2, A6
              Manage categories (admins)          R5

Pushed on top of the shell:
  /event        event details, Save, admin buttons  E4, S1, R2-R4
  /event-form   submit or edit a Pending event      U1, U3
  /categories   add, rename, hide (admins only)     R5
  /login, /signup, /verify-email                    A1-A4
```

- The app **starts on Home**, also for guests. Before, it started on Sign In with Home underneath, so pressing Back skipped sign-in. Now browsing without an account is allowed on purpose (requirement: guests browse), and sign-in is pushed on top only when needed, so Back always returns to where you were.
- After signing in (or verifying), the app pops back to the shell instead of opening a new Home, so there is only ever one shell.

## 2. Who sees what

`Session` (`lib/services/session.dart`) listens to Firebase Auth and to the user's `users/{uid}` document, and answers:

| Question | Used for |
|---|---|
| `isSignedIn` | Settings shows the profile or "Sign in" |
| `needsVerification` | member-only screens ask to verify first |
| `isMember` (verified + profile) | Save, Submit, Saved tab |
| `isAdmin` | Review tab, approve / reject / unpublish buttons |

`MemberGate` (`lib/widgets/member_gate.dart`) wraps the member-only tabs. A guest sees why they need an account and a Sign in button, never an empty screen. An account created in the Firebase console (the demo account) has no profile yet, so the gate offers "Create my profile".

The app hiding a button is only for convenience. The **security rules** decide what is really allowed (docs/api.md), so a modified app still cannot approve events or skip the 5-pending limit.

## 3. How screens get data

- `AppServices` (`lib/services/app_services.dart`) creates every repository once. `AppScope` puts it above all screens; a screen reads `context.services.events` or `context.session`.
- Tests build `AppServices` with a fake Firestore and a mock Auth, so the same screens run in tests without Firebase.
- Lists use `StreamBuilder` on repository streams, so they update live (e.g. an approved event appears in the feed at once).
- Each list has a loading, empty and error state (`MessageView`, requirement E5).
- Categories and campuses are loaded once (`CatalogBuilder`) and shown by name.

No state-management package was added: Flutter's own `InheritedNotifier`, `StreamBuilder` and `FutureBuilder` are enough for this size of app and easier to explain.

## 4. Details worth knowing

- **Times:** stored in UTC, shown in Kigali time (UTC+2, no daylight saving) by `lib/core/utils/kigali_time.dart`. The form's date and time pickers work on the Kigali clock.
- **Search:** Firestore allows one `array-contains` per query and there is no index for category + word together, so the first word goes to Firestore and the other words (and the category, while searching) are checked on the phone.
- **Server timestamps:** right after a write, Firestore shows the change from the phone's cache before the server time exists. `fromFirestore` uses the phone's clock until then, so screens never crash on a missing date.
- **Images:** no uploads on the free plan, so each category has an icon and colour (`CategoryStyle`). An event can link to a poster (`EventPoster`), shown on its card and details page; if the link fails, the category panel shows instead. On the web, `WebHtmlElementStrategy.fallback` shows posters from hosts that send no CORS header.
- **Registration link:** opened with the `url_launcher` package (the standard Flutter way to open a link in the browser).
- **Accessibility:** buttons are real buttons (the old "Sign Up" text link was a `GestureDetector`, invisible to screen readers), icon buttons have tooltips, and the sign-in labels wrap at large font sizes instead of overflowing.
- **Material import:** Flutter 3.47 moved the Material widgets out of the SDK into the `material_ui` package, and `package:flutter/material.dart` is now deprecated. Every file imports `package:material_ui/material_ui.dart` instead, so `flutter analyze` reports no issues.
- **Shared form pieces:** the sign-in and sign-up screens use the same field label (`FieldLabel`) and error box (`FormErrorBanner`) from `lib/screens/auth/widgets/form_parts.dart`, so a style change happens in one place.
- **Wide screens:** `AppFrame` (`lib/widgets/app_frame.dart`, used in `MaterialApp.builder`) keeps the app in a centred 760 px column on a laptop; phones are unchanged. Posters keep their shape (`aspectRatio`): a 2.4:1 banner on cards, the whole poster on the details page.

## 5. Running against Firebase

Until the real Firebase project exists (Step 7), `lib/services/firebase_setup.dart` connects to the local emulators with the project id `demo-isango`. A `demo-` project can only reach emulators, so nothing in this file is secret. See the README for the three commands to run it.

## 6. Reminders and calendar (S2, S3)

- **Reminders** (`lib/services/reminders.dart`, `reminder_sync.dart`): `planReminders` works out which reminders to set: 1 hour before each upcoming saved event, the soonest 50, nothing when the Settings switch is off. `ReminderSync` watches the saved list and the switch and replaces all reminders whenever either changes; signing out clears them. `LocalReminders` shows them with the `flutter_local_notifications` package, scheduled by the phone itself, so no server is needed (free Spark plan). It uses Android's "inexact" mode, which needs no special alarm permission but may arrive a few minutes late. Permission is asked after the first save, or when the switch is turned on.
- **Add to calendar** (`lib/services/calendar.dart`): on phones the `add_2_calendar` package opens the phone's calendar app with the event filled in (no calendar permission on Android; iPhone asks once). On the web it opens a Google Calendar link.
- **Platform setup:** Android needs desugaring (in `android/app/build.gradle.kts`), the reminder receivers and a calendar "query" in `AndroidManifest.xml`. iPhone needs the notification delegate in `AppDelegate.swift`, calendar text in `Info.plist`, and iOS 15 or newer (Firebase).
- **Builds:** CI builds the Android APK on every PR. A separate "iPhone build" workflow builds for iPhone on a Mac when iPhone files or packages change (or by hand).

## 7. Not in this step

- **Managing categories in the app (R5):** admins can add or rename categories in the Firebase console for now.
