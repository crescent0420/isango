# Isango: API design (Step 3)

Isango has no server of its own. The app talks straight to Cloud Firestore, so the **API is the list of reads and writes the app may do**, and **`firestore.rules` is the server-side code that allows or refuses each one**. Anyone could call Firestore without the app, so the rules, not the app, are what keep data safe.

- Rules: [`firestore.rules`](../firestore.rules)
- Tests: [`rules-tests/rules.test.js`](../rules-tests/rules.test.js), 43 tests against the Firestore emulator, one group per row of the permission matrix.

## 1. Who is who in the rules

| Role | How the rules recognise it |
|---|---|
| Guest | `request.auth == null` (or signed in but not yet a member) |
| Member ("Student") | signed in **and** `email_verified` **and** the email is a UR address (`@ur.ac.rw` or `*.ur.ac.rw`) or in `config/access.allowedEmails` |
| Admin | a member whose `users/{uid}.role` is `admin` |

`email_verified` and the email come from the Firebase sign-in token, so a user can't fake them.

## 2. Operations

Every operation the app will make, in the order of the requirements. "Batch" means several writes sent together that succeed or fail as one.

| # | Operation (requirement) | Firestore call | Allowed for | Key checks in the rules |
|---|---|---|---|---|
| 1 | Create profile at sign-up (A1) | `set users/{uid}` | the new user, before verifying | own uid; allowed email; `role = student`, `remindersOn = true`, `pendingCount = 0`; email equals the token's |
| 2 | Read own profile (P1) | `get users/{uid}` | that user | own uid only, admins included |
| 3 | Rename, reminders on/off (P1, P2) | `update users/{uid}` | that user | only `fullName`, `remindersOn`, `updatedAt` change |
| 4 | Home feed, filters, search (E1–E3) | `query events where status == approved` (+ `categoryId`, `titleWords array-contains`, order `startAt`) | everyone | query must ask for approved events only |
| 5 | Event detail (E4) | `get events/{id}` | everyone if approved; author; admin | |
| 6 | Categories and campuses | `query categories`, `query campuses` | everyone | |
| 7 | Submit event (U1, U4) | batch: `set events/{newId}` + `update users/{uid}` (`pendingCount + 1`, `counterEventId = newId`) | member | status `pending`; author = caller; name copied from profile; field limits; start in future, end after start; active category and campus; counter ≤ 5 and paired with this event |
| 8 | My submissions (U2) | `query events where submittedBy == uid order createdAt desc` | the author | |
| 9 | Edit pending submission (U3) | `update events/{id}` | the author, while pending | only content fields change; same field limits |
| 10 | Withdraw (U3) | batch: `update events/{id}` (`status = withdrawn`) + counter − 1 | the author, while pending | only `status`, `updatedAt` change; counter paired |
| 11 | Review queue (R1) | `query events where status == pending order createdAt` | admin | |
| 12 | Approve (R2) | batch: `update events/{id}` (`status = approved`, `reviewedBy`, `reviewedAt`) + author's counter − 1 | admin | from pending only; reviewer = caller; time = server time |
| 13 | Reject (R3) | as 12 with `status = rejected` + `rejectionReason` | admin | reason 10–300 characters |
| 14 | Unpublish (R4) | `update events/{id}` (`status = unpublished`) | admin | from approved only |
| 15 | Save event (S1) | `set users/{uid}/savedEvents/{eventId}` | member, own list | event exists and is approved; title and start copied exactly |
| 16 | Saved list, unsave (S1) | `query` / `delete` on own `savedEvents` | that user | own list only |
| 17 | Manage categories, campuses (R5) | `set categories/{id}`, `set campuses/{id}` | admin | exact fields; name 2–40 |
| 18 | Anything else | deletes of events, users, categories; any `config` access | nobody | `allow ... if false` |

## 3. Why the counter is paired with an event

Firestore rules can't count documents, so "at most 5 pending" (U4) uses the `pendingCount` field. To stop someone lowering their own counter without a real change, every counter write must name the event in `counterEventId`, and the rules check, inside the same batch, that this event was just created (+1) or just left Pending (−1). A counter write on its own is refused (tested).

## 4. Errors the app will see

A refused call fails with `permission-denied`. The app (Step 5) shows a plain message and never the raw error. Validation runs in the app first using `EventRules` and `isUrEmail`, so a normal user should never hit a rules refusal.

## 5. Running the tests

```bash
cd rules-tests
npm ci
npm test   # starts the Firestore emulator, runs the tests, stops it
```

Needs Node 22+ and Java 25+ (the Firebase emulator requires it). CI runs the same command.
