# Isango

Isango is a Flutter app (Android and web) where the University of Rwanda community finds campus events, saves them with a reminder, and submits new events that an admin approves before they go public. The backend is Firebase (Authentication + Cloud Firestore) on the free Spark plan.

## Status

Work in progress, rebuilt in 7 steps: Requirements, Database design, API (security rules) design, Backend, Frontend, Testing, Deployment.

- Done: theme, navigation shell, the Sign In, Sign Up and Verify Email screens, Firestore security rules, and the Firebase data layer in `lib/data/` (not yet connected to the screens; that is Step 5).
- Requirements: [docs/requirements.md](docs/requirements.md). Database: [docs/database.md](docs/database.md). API and security rules: [docs/api.md](docs/api.md).

## Getting started

1. Install Flutter (stable, 3.50 or newer) and check it with `flutter doctor`.
2. `flutter pub get`
3. `flutter run` (Android device or emulator) or `flutter run -d chrome` (web).
4. `flutter test` runs the Dart tests.
5. Security rules and seed tests: `cd rules-tests && npm ci && npm test` (Node 22+, Java 25+).
6. Load categories and campuses into a local emulator: `cd rules-tests && npm run seed:emulator`.

## Project structure

```text
lib/
  app.dart              routes and MaterialApp
  core/constants/       route names
  core/theme/           colours, spacing, radii, text styles
  data/models/          plain Dart models and validation rules
  data/repositories/    Firebase reads and writes, one class per collection
  screens/              one folder per screen (auth, home, saved, submit, settings)
  widgets/              shared widgets (bottom navigation)
test/                   widget, model and repository tests
rules-tests/            security rules tests and the seed script (Node)
seed/                   starting categories, campuses and config
docs/                   requirements and design documents
```

## Credits

This project started from the course starter [iPelino/isango_app](https://github.com/iPelino/isango_app) by Pelin Mutanguha (app shell, theme tokens, navigation and placeholder screens, May 2026). The authentication screens and everything after are by Ishimwe Crescent.
