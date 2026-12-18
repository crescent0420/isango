# Isango: Requirements (Step 1)

Isango is a mobile and web app where people at the University of Rwanda (UR) find campus events, save the ones they care about, and submit their own events for review.

This document says **what** the app must do, before we design the database (Step 2) or write code.

## 1. Where the project starts from

- The project began as a fork of the course starter `iPelino/isango_app` (week 11). The starter gave the theme, routes, bottom navigation and four empty screens.
- Crescent added the Sign In, Sign Up and Verify Email screens and 5 widget tests (May 2026).
- There is no backend yet. Sign in accepts anything after a 0.6 second wait. There are no events.
- **Decided (Crescent, 2026-12-17):** the backend is **Firebase**.

## 2. Users and roles

| Role | Who | What they can do |
|---|---|---|
| Guest | Anyone who opens the app, not signed in | Browse and search **published** events, open event details |
| Student | Signed in with a **verified UR email** (or the allow-listed demo account) | Everything a guest can do, plus save events, set reminders, submit events, see the status of their own submissions, edit their profile |
| Admin | A student whose role is set to `admin` by hand in the Firebase console | Everything a student can do, plus approve or reject submitted events, unpublish or edit any event, manage categories |

- Guests can browse. This lets a recruiter try the app without an account, and it fixes the current bug where Back on the login screen opens Home anyway.
- Nobody can make themselves an admin from the app. The role lives in the database and only an admin (or the console) can change it.

## 3. Features (what the app must do)

Each feature has an ID so tests and PRs can refer to it.

### Accounts (A)
- **A1 Sign up** with full name, email and password (at least 8 characters; the current screens say 6). Firebase sends a verification email.
- **A2 Verify email.** The Verify Email screen shows the address used, lets the user resend the email (at most once per 60 seconds), and has an "I've verified" button that rechecks.
- **A3 Sign in** with email and password. Wrong details show one general message (we don't say which field was wrong).
- **A4 Forgot password** sends Firebase's reset email.
- **A5 Stay signed in** after closing the app. **A6 Sign out** from Settings.
- **A7 Email rule (decided):** sign-up accepts only University of Rwanda addresses: ending in `@ur.ac.rw` or any `.ur.ac.rw` subdomain (for example `stud.ur.ac.rw`). One demo account for recruiters is allowed through an allow-list (`config/access.allowedEmails`) that only an admin edits in the Firebase console.

### Discovering events (E)
- **E1 Home feed:** upcoming published events, soonest first. Past events are hidden from the feed.
- **E2 Filter** by category (for example Academic, Sports, Culture, Career, Tech, Religious, Clubs) and by date ("Today", "This week", "All upcoming").
- **E3 Search** by words in the title.
- **E4 Event detail:** title, category, date and time, end time, venue (campus + place), organizer name, description, an optional registration link, and a Save button.
- **E5 Empty, loading and error states** on every list. Nothing is left blank.

### Saving and reminders (S)
- **S1 Save / unsave** an event. The Saved tab lists saved events, upcoming first, then past.
- **S2 Reminder:** when an event is saved, the phone shows a local notification 1 hour before it starts (Android and iPhone app). The web version shows saved events but no notification. Turning reminders off in Settings, unsaving, or signing out removes them.
- **S3 Add to calendar (added by Crescent, 2026-12-17):** every published event has an "Add to calendar" button, also for guests. On Android and iPhone it opens the phone's own calendar app with the title, time, place and description filled in; the user saves it there. On the web it opens Google Calendar the same way. The app never reads the user's calendar.

### Submitting events (U)
- **U1 Submit form:** title, category, campus, venue, start, end, description, organizer name, optional registration link, optional poster image link (with a preview). All fields are validated (end after start, start in the future, links must be https).
- **U2 My submissions** list with status: Pending, Approved (published), Rejected (with the admin's reason).
- **U3** A student can edit or withdraw a submission **only while it is Pending**.
- **U4** At most 5 pending submissions per student, to limit spam.

### Admin review (R)
- **R1 Review queue** of Pending events, oldest first.
- **R2 Approve** publishes the event. **R3 Reject** needs a reason, which the student sees.
- **R4 Unpublish** an approved event (for example a cancelled event). It disappears from the feed but stays in the database.
- **R5 Categories** can be added, renamed or hidden by an admin (Settings, Manage categories). They are never deleted, because old events point at them.

### Settings and profile (P)
- **P1** Profile shows name and email; the name can be changed.
- **P2** Settings: sign out, turn reminders on or off, app version, an "About" note that credits the course starter.

## 4. Business rules

1. Only **Approved** events are visible to guests and students.
2. An event's status moves only like this: Pending → Approved, Pending → Rejected, Pending → Withdrawn (by its author), Approved → Unpublished (by an admin). Nothing goes back to Pending.
3. The server (Firestore security rules) enforces rules 1, 2, the role checks and U3/U4. The app also checks them, but the app alone is never trusted.
4. Times are stored in UTC and shown in Kigali time (UTC+2).
5. Deleting is avoided: rejected, withdrawn and unpublished events are kept with their status.

## 5. Non-functional requirements

- **Platforms:** Android and web (Flutter). **iPhone (decided by Crescent, 2026-12-17):** the same code supports iPhone and CI checks that it builds on a Mac; installing on a real iPhone or publishing to the App Store needs an Apple developer account and is not part of this version.
- **Cost:** must stay on Firebase's free **Spark** plan. Because of that:
  - **No Cloud Functions** (they need the paid Blaze plan). All rules live in Firestore security rules.
  - **No image upload** (Cloud Storage now needs the Blaze plan). An event can link to a poster hosted elsewhere (added after v1.0.1); without one, it shows an illustration for its category.
  - **No server push notifications** (sending them needs a server). Reminders are local notifications on the phone (S2).
- **Security:** no secrets in the repo. Firebase web config is public by design; protection comes from security rules, which get their own tests (Step 6).
- **Accessibility:** text scales with the phone's font size, tap targets at least 48 px, colour contrast at least 4.5:1, screen reader labels on icon buttons.
- **Language:** English for this version.
- **Quality:** `flutter analyze` clean, widget tests for each screen, security rule tests, CI on every PR.

## 6. Out of scope for this version

Image uploads, push notifications from the server, comments or likes, ticket sales or payments, chat, an iPhone App Store release, other languages. (Calendar export moved into scope as S3.)

## 7. Decisions (Crescent, 2026-12-17)

| # | Question | Decision |
|---|---|---|
| Q1 | Limit sign-up to UR emails? | Yes: `@ur.ac.rw` or any `.ur.ac.rw` subdomain, plus one allow-listed demo account (see A7). |
| Q2 | Campus list | Nyarugenge, Gikondo, Remera, Huye, Rukara, Busogo, Nyagatare (seeded; admins can add more). |
| Q3 | Standalone repo | Yes: this repo, `crescent0420/isango`, with the full history. The old fork stays until Crescent decides. |
| Q4 | Course workflows and templates | Replaced by the project's own CI and templates (separate PR). |

## 8. Full requirements document

The longer version, with the data model (ERD), the permission matrix and the status-flow diagram, is the shared document [Isango: User Requirements Document](https://claude.ai/artifact/JtkW5iGurfmJNLZb8AQ3Sk). The data model becomes `docs/` files in Step 2.
