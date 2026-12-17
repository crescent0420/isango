# Isango

Isango is a Flutter app (Android and web) where the University of Rwanda community finds campus events, saves them with a reminder, and submits new events that an admin approves before they go public. The backend is Firebase (Authentication + Cloud Firestore) on the free Spark plan.

## Status

Work in progress, rebuilt in 7 steps: Requirements, Database design, API (security rules) design, Backend, Frontend, Testing, Deployment.

- Done (Steps 1-5): requirements, Firestore data model and security rules, the Firebase data layer, and every screen: guest browsing with search and filters, event details, sign up / verify / sign in, saving events, submitting and editing events, the admin review queue and settings.
- Also done: reminders 1 hour before saved events (Android and iPhone) and "Add to calendar" (phone calendar app, Google Calendar on the web).
- Step 6 (testing): 109 Flutter tests (91% line coverage), 47 security-rules tests and an end-to-end test of the real web app. See [docs/testing.md](docs/testing.md).
- Step 7 (deployment): web app on Firebase Hosting at https://isango-app-3d075.web.app (deployed from `main` once the secrets in docs/deployment.md are added), Android APK on GitHub Releases. See [docs/deployment.md](docs/deployment.md). A normal `flutter run` uses the Firebase emulators on your computer; add `--dart-define=FIREBASE_ENV=live` to use the live project.
- Platforms: Android and web; the iPhone app is built in CI (not signed or published).
- Docs: [requirements](docs/requirements.md), [database](docs/database.md), [API and security rules](docs/api.md), [screens and app structure](docs/frontend.md).

## Getting started

You need Flutter (stable, 3.50 or newer), Node 22+ and Java 25+ (for the Firebase emulators).

1. `flutter pub get`, then `cd rules-tests && npm ci`.
2. **Terminal 1:** `cd rules-tests && npm run emulators` starts the local Auth and Firestore emulators (data is wiped when you stop them).
3. **Terminal 2:** `cd rules-tests && npm run seed:local` loads the categories and campuses.
4. **Terminal 3:** `flutter run -d chrome` (web) or `flutter run` (Android emulator).
5. Sign up with any address ending in `ur.ac.rw`. The emulator sends no real email: the verification link is printed in terminal 1. Open it, then tap "I've verified my email".
6. To try the admin side: `cd rules-tests && npm run role:local -- admin you@ur.ac.rw`, then sign out and in again.

Tests:

- `flutter test`: models, repositories and screens (uses a fake Firestore, no emulator needed).
- `cd rules-tests && npm test`: security rules and the developer scripts against the emulators.
- `cd e2e && npm run test:emulators`: the real web build in Chromium against the emulators (build the web app first; steps in [docs/testing.md](docs/testing.md)).

## Project structure

```text
lib/
  main.dart             starts Firebase (emulators, or live with FIREBASE_ENV=live) and the app
  app.dart              routes and MaterialApp
  core/constants/       route names, app version
  core/theme/           colours, spacing, radii, text styles
  core/utils/           Kigali time formatting
  data/models/          plain Dart models and validation rules
  data/repositories/    Firebase reads and writes, one class per collection
  services/             AppServices (all repositories) and Session (who is signed in)
  screens/              shell (tabs), home, event, saved, submit, review, settings, auth
  widgets/              shared widgets (event card, messages, sign-in gate, ...)
test/                   widget, model, repository and app-flow tests
rules-tests/            security rules tests and developer scripts (Node)
e2e/                    end-to-end tests of the web app (Playwright)
tool/                   check_coverage.dart, used by CI
seed/                   starting categories, campuses and config
docs/                   requirements and design documents
```

## Credits

This project started from the course starter [iPelino/isango_app](https://github.com/iPelino/isango_app) by Pelin Mutanguha (app shell, theme tokens, navigation and placeholder screens, May 2026). The authentication screens and everything after are by Ishimwe Crescent.
