# Deployment (Step 7)

Isango runs on the free Firebase **Spark** plan. Nothing here needs a payment card.

| Part | Where | How it gets there |
|---|---|---|
| Web app | Firebase Hosting: https://isango-app-3d075.web.app | `.github/workflows/deploy.yml`, on every push to `main` |
| Security rules + indexes | Firestore, project `isango-app-3d075` | same workflow |
| Starting data (categories, campuses) | Firestore | same workflow, run by hand with **seed** ticked (once) |
| Android app | GitHub Releases (`isango-<version>.apk`) | `.github/workflows/release.yml`, when a release with a `v*` tag is published |
| iPhone app | not published | CI only checks that it builds (decision 2026-12-17) |

## The Firebase project

- Project **Isango App**, id `isango-app-3d075` (it already existed and was empty, so it is reused).
- **Firestore:** `(default)` database, Standard edition, location `africa-south1` (Johannesburg, the closest region to Kigali). The location cannot be changed later.
- **Authentication:** Email/Password is on. Google sign-in is also on from earlier, but the app does not use it.
- **Apps:** web app `isango_app (web)`, and Android app `Isango (Android)` with package `io.github.crescent0420.isango`. The older `ur.ac.rw.isango.*` Android and iOS registrations come from the course starter and are not used.

## Emulators or live: one switch

`lib/services/firebase_setup.dart` reads a build setting:

```bash
flutter run                                   # emulators (default, safe)
flutter run --dart-define=FIREBASE_ENV=live   # the live project
```

The live settings are in `lib/services/firebase_options_live.dart`. They are public identifiers, not
passwords: every visitor's browser receives them anyway. The data is protected by `firestore.rules`.

## Secrets (only the repo owner adds these, in GitHub → Settings → Secrets and variables → Actions)

| Secret | What it is | Made where |
|---|---|---|
| `FIREBASE_SERVICE_ACCOUNT` | the whole JSON key of the Firebase Admin service account | Firebase console → Project settings → Service accounts → Generate new private key |
| `ANDROID_KEYSTORE_BASE64` | the Android signing key file, as base64 text | `keytool` on your computer (below) |
| `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` | the two passwords you chose for it | you |
| `ANDROID_KEY_ALIAS` | the key's name, for example `isango` | you |

Never commit these. `.gitignore` blocks `*.jks`, `*.keystore`, `android/key.properties` and service account files.

### Making the Android signing key (once)

Keep the `.jks` file and its passwords safe (for example in a password manager). Every future update of the
app must be signed with the same key, or phones refuse to install it over the old version.

```bash
keytool -genkeypair -v -keystore isango-release.jks -alias isango \
  -keyalg RSA -keysize 2048 -validity 10000
# Windows PowerShell: turn it into one line of base64 text for the secret
[Convert]::ToBase64String([IO.File]::ReadAllBytes("isango-release.jks")) | Set-Clipboard
```

## Browser caching

Flutter's `main.dart.js` and `flutter_bootstrap.js` keep the same names in every build.
Firebase Hosting lets browsers keep files for an hour by default, so a returning visitor
could see the old app for up to an hour after a deploy. `firebase.json` sends
`Cache-Control: no-cache` for `.js` and `.json` files (and `index.html`): the browser still
keeps them, but asks the server first whether they changed, so a new deploy shows at once.

## First deploy, in order

1. Add the secrets above.
2. Merge the Step 7 pull request. The **Deploy** workflow runs: tests, web build, then hosting, rules and indexes.
3. GitHub → Actions → Deploy → **Run workflow** with **seed** ticked: loads the categories and campuses.
4. Sign up on the live site with your UR email and verify it.
   If the verification email never arrives (university mail servers can drop mail from `firebaseapp.com`),
   run **Deploy** with **verify_email** set to that address, then sign in again.
5. Sign in once after verifying (this creates your profile), then run **Deploy** again with **admin_email**
   set to your email: your account becomes an admin.
6. Optional, for demos: run **Deploy** with **sample_events** ticked. It adds 6 approved sample events
   (`seed/sample-events.json`) starting 3 to 15 days later, each with a poster from `web/posters/`
   (drawn by `tool/make_posters.py`). Every description ends with "Sample event added to show how
   Isango works." Run it again later to move the dates forward; it overwrites the same 6 events.
7. Android: on GitHub, **Releases → Draft a new release**, type a new tag such as `v1.0.0`, and **Publish**. (Or push the tag from a terminal.) The **Android release** workflow builds the signed APK and attaches it to that release in about 10 minutes.

## Checking that it works

- Open https://isango-app-3d075.web.app as a guest: the feed loads (empty until events are approved, or after **sample_events**).
- Sign up, verify, save an event, submit one; as admin, approve it; it appears in the feed.
- Install the APK on an Android phone and repeat; turn on reminders and use "Add to calendar".

## Limits of the free plan

The Spark plan allows about 50,000 document reads and 20,000 writes per day, and 10 GB of hosting
transfer per month. That is plenty for a campus demo. If it is ever exceeded, Firebase pauses the
service until the next day; it never charges.
