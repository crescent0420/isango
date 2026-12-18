# Testing (Step 6)

Isango is tested at four levels. Each level catches a different kind of
mistake, from a single rule up to the whole app in a browser.

| Level | What it checks | Where | Count | Run with |
|---|---|---|---|---|
| Unit | Rules and logic on their own: models, validation, time zones, reminder planning, error messages | `test/data`, `test/core_*`, `test/services_test.dart` | 74 | `flutter test` |
| Widget | One screen or the whole app on a fake Firestore (`fake_cloud_firestore`) and fake sign-in (`firebase_auth_mocks`) | `test/screens`, `test/app` | 35 | `flutter test` |
| Security rules | Every Firestore read and write rule, on the real Firestore emulator | `rules-tests/rules.test.js`, `seed.test.js` | 47 | `cd rules-tests && npm test` |
| End-to-end | The real web build in Chromium, signed in through the Auth emulator, writing to the Firestore emulator | `e2e/app.spec.js` | 3 | see below |

All four run in GitHub Actions on every pull request (`.github/workflows/ci.yml`),
together with the Android build and, when phone code changes, the iPhone build.

## Coverage

`flutter test --coverage` writes `coverage/lcov.info`. CI then runs
`dart run tool/check_coverage.dart 85`, which fails the build if fewer than
85% of the lines in `lib/` are run by the tests.

- Before Step 6: 72.1% (75 tests). After Step 6: 91.2% (109 tests).
- The least covered file is `lib/services/reminders.dart` (42%). The part
  that is not covered is `LocalReminders`, which only calls the
  notifications plugin. That plugin needs a real phone, so it is replaced by
  `FakeReminders` in tests. The logic that decides *which* reminders to
  schedule (`planReminders`) is fully tested.
- `lib/services/calendar.dart` is similar: `DeviceCalendar` opens the
  phone's calendar app. The part that builds the calendar entry and the
  Google Calendar link is tested.

## Bugs the new tests found

Writing the Step 6 tests found three small bugs, fixed in the same pull request:

1. **Settings, change name:** the text box's controller was thrown away while
   the dialog was still closing, which crashes debug builds. The dialog now
   owns its controller and disposes it when it is gone.
2. **Event details, after Approve, Reject or Unpublish:** the screen reloaded
   with `setState(() => future)`, which returns a value from `setState`.
   Debug builds stop on that. It now uses a block body.
3. **Verify Email:** the "Resend Verification Email" label could run past the
   edge of the button on a narrow phone with large text. It now wraps.

## Requirement → test map

Requirement IDs come from `docs/requirements.md`.

| ID | Requirement | Tested by |
|---|---|---|
| A1 | Sign up, password 8+ | `sign_up_screen_test` (rules, success), `other_repositories_test` (signUp), e2e student |
| A2 | Verify email | `verify_email_screen_test`, `more_flows_test` (member gate), `auth_repository_test` (checkVerified), e2e student |
| A3 | Sign in, one general error | `sign_in_screen_test`, `auth_repository_test`, e2e admin |
| A4 | Forgot password | `auth_repository_test` (sendPasswordReset, error message) |
| A5 | Stay signed in | Firebase keeps the session; not tested automatically |
| A6 | Sign out | `app_flow_test` (sign out, reminders cleared), `other_repositories_test` |
| A7 | UR emails only | `sign_up_screen_test`, `user_and_email_test`, rules tests |
| E1 | Feed: approved, upcoming, soonest first | `event_repository_test`, `app_flow_test` (guest), e2e guest |
| E2, E3 | Filter and search | `event_repository_test`, `app_flow_test` |
| E4 | Event details, posters | `app_flow_test`, `event_poster_test`, e2e guest (poster from a host with no CORS header), e2e wide screen (sample events' posters) |
| E5 | Empty, loading, error states | `more_flows_test` (empty Home, Saved, Review), `app_flow_test` (no matching events). Error states are not forced in tests yet |
| S1 | Save, Saved tab (upcoming, then past) | `app_flow_test`, `more_flows_test` (Past section, unsave), e2e student |
| S2 | Reminder 1 hour before | `services_test` (planReminders), `app_flow_test` (on/off, sign-out) |
| S3 | Add to calendar | `services_test` (Google link), `app_flow_test` (guest) |
| U1 | Submit form and validation (incl. poster link + preview) | `event_test` (EventRules), `app_flow_test`, `event_poster_test`, rules tests, e2e student |
| U2 | My submissions with status | `app_flow_test`, e2e student |
| U3 | Edit or withdraw only while Pending | `more_flows_test` (edit), `app_flow_test` (withdraw), `event_repository_test`, rules tests |
| U4 | At most 5 pending | `event_repository_test`, rules tests |
| R1, R2 | Review queue, approve | `app_flow_test` (admin), e2e admin |
| R3 | Reject needs a reason | `app_flow_test`, `event_repository_test`, rules tests |
| R4 | Unpublish | `more_flows_test` (from details), `event_repository_test` |
| R5 | Admin adds, renames, hides categories | `categories_test` (rules for names and ids, add reaches the feed filters, rename and hide, students don't see it), rules tests |
| P1 | Profile, change name | `more_flows_test` (Settings) |
| P2 | Settings | `app_flow_test`, `more_flows_test` (guest view) |

## What is not tested automatically

These need a real device or the real Firebase project, so they are checked by hand:

- Notifications appearing on an Android phone or iPhone (S2).
- The phone's calendar app opening with the event filled in (S3).
- Installing and running on an iPhone (CI only checks that it builds).
- Real verification and reset emails arriving (the emulator only logs them).
- The real Firebase project and hosting (Step 7).

## Running the end-to-end tests on your computer

You need Flutter, Node.js 22 and Java 25 (for the emulators).

```bash
flutter build web --release
cd rules-tests && npm ci && cd ..      # Firebase CLI for the emulators
cd e2e && npm ci
npx playwright install chromium        # first time only
npm run test:emulators                 # starts emulators, runs tests, stops them
```

The test data is made fresh on every run by `e2e/global-setup.js`: it empties
the emulators, loads `seed/categories.json` and `seed/campuses.json`, creates an
admin with a random password for that run, and adds three events. The last test
(`wide-screen.spec.js`) adds the sample events and checks the feed on a 1280 px
window. No real Firebase project or password is used.

The sample events themselves are checked in `rules-tests/seed.test.js`: same
limits as the app, existing category, campus and poster file, Kigali start time.
The wide-screen column is checked in `test/widgets/app_frame_test.dart`.
