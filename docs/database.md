# Isango: Database design (Step 2)

Isango stores its data in **Cloud Firestore**, Firebase's document database. Instead of SQL tables there are **collections** of **documents**; each document is a set of fields, like one JSON object. This file is the single description of what is stored, and the Dart classes in `lib/data/models/` match it field for field.

## 1. Collections at a glance

| Collection | Document id | What one document is | Who creates it |
|---|---|---|---|
| `users` | Firebase Auth uid | One person's profile and role | The app, at sign-up |
| `events` | Firestore auto id | One submitted event | A student (as Pending) |
| `categories` | slug, e.g. `sports` | A category to filter by | Seed / admin |
| `campuses` | slug, e.g. `huye` | A UR campus | Seed / admin |
| `users/{uid}/savedEvents` | the event's id | One event a user saved | That user |
| `config` | `access` | App settings (demo allow-list) | Admin, in the console |

## 2. Relationships (ERD)

Firestore has no foreign keys or joins. A link is a field that holds another document's id, and the security rules (Step 3) check that the linked document exists.

```mermaid
erDiagram
    USERS ||--o{ EVENTS : "submits (submittedBy)"
    USERS ||--o{ EVENTS : "reviews (reviewedBy, admin)"
    CATEGORIES ||--o{ EVENTS : "groups (categoryId)"
    CAMPUSES ||--o{ EVENTS : "hosts (campusId)"
    USERS ||--o{ SAVED_EVENTS : "saves (subcollection)"
    EVENTS ||--o{ SAVED_EVENTS : "is saved as (doc id)"

    USERS {
        string uid PK "= Auth uid"
        string fullName
        string email
        string role "student | admin"
        bool remindersOn
        int pendingCount "0 to 5"
        string counterEventId "optional"
        timestamp createdAt
        timestamp updatedAt
    }
    EVENTS {
        string id PK
        string title
        array titleWords
        string description
        string categoryId FK
        string campusId FK
        string venue
        timestamp startAt
        timestamp endAt
        string organizerName
        string registrationUrl "optional"
        string posterUrl "optional"
        string status
        string submittedBy FK
        string submitterName
        string reviewedBy FK "optional"
        timestamp reviewedAt "optional"
        string rejectionReason "optional"
        timestamp createdAt
        timestamp updatedAt
    }
    CATEGORIES {
        string id PK
        string name
        string iconKey
        bool active
        int sortOrder
    }
    CAMPUSES {
        string id PK
        string name
        bool active
        int sortOrder
    }
    SAVED_EVENTS {
        string eventId PK "and FK"
        string eventTitle
        timestamp eventStartAt
        timestamp savedAt
    }
```

`users` and `events` are linked many-to-many through `savedEvents`: a user saves many events, and an event is saved by many users.

## 3. Fields and constraints

All times are stored as Firestore timestamps (UTC) and shown in Kigali time (UTC+2). `createdAt` and `updatedAt` are set with the server's clock.

### `users/{uid}`

| Field | Type | Rule |
|---|---|---|
| `fullName` | string | 2 to 80 characters, trimmed |
| `email` | string | lowercase; must match the Auth email; UR address (`@ur.ac.rw` or `*.ur.ac.rw`) or in `config/access.allowedEmails` |
| `role` | string | `student` on create; only changed in the console to `admin` |
| `remindersOn` | bool | `true` on create |
| `pendingCount` | int | 0 to 5; +1 when the user submits, −1 when that event leaves Pending (same batch write) |
| `counterEventId` | string (absent at first) | id of the event whose change last moved `pendingCount`; the rules use it to check the counter and the event change together |
| `createdAt`, `updatedAt` | timestamp | server time |

### `events/{id}`

| Field | Type | Rule |
|---|---|---|
| `title` | string | 5 to 100 characters |
| `titleWords` | array of strings | lowercase words of the title, 2+ letters, no repeats, max 20 (for search) |
| `description` | string | 20 to 2,000 characters |
| `categoryId` | string | an active category's id |
| `campusId` | string | an active campus's id |
| `venue` | string | 2 to 120 characters |
| `startAt` | timestamp | in the future when submitted |
| `endAt` | timestamp | after `startAt` |
| `organizerName` | string | 2 to 80 characters |
| `registrationUrl` | string or null | empty, or an `https://` link up to 300 characters |
| `posterUrl` | string, null or missing | optional poster image: an `https://` link up to 300 characters. Events from before posters have no such field, and phones on an older app version don't send it, so the rules allow it to be missing |
| `status` | string | `pending`, `approved`, `rejected`, `withdrawn`, `unpublished`; `pending` on create; moves only as in requirements rule 2 |
| `submittedBy` | string | the author's uid; never changes |
| `submitterName` | string | copied from the author's `fullName` |
| `reviewedBy`, `reviewedAt` | string, timestamp or null | set when an admin approves, rejects or unpublishes |
| `rejectionReason` | string or null | 10 to 300 characters, required when `status` is `rejected` |
| `createdAt`, `updatedAt` | timestamp | server time |

### `categories/{id}` and `campuses/{id}`

| Field | Type | Rule |
|---|---|---|
| `name` | string | 2 to 40 characters |
| `iconKey` (categories only) | string | which bundled illustration to show |
| `active` | bool | inactive ones stay on old events but can't be picked |
| `sortOrder` | int | display order |

### `users/{uid}/savedEvents/{eventId}`

| Field | Type | Rule |
|---|---|---|
| `eventTitle` | string | copied from the event when saved |
| `eventStartAt` | timestamp | copied from the event, used for sorting and the reminder |
| `savedAt` | timestamp | server time |

### `config/access`

| Field | Type | Rule |
|---|---|---|
| `allowedEmails` | array of strings | lowercase emails allowed besides UR addresses (the recruiter demo account). Edited only in the console. |

## 4. Copied (denormalized) fields

Firestore charges per document read and has no joins, so a few values are copied:

- `events.submitterName`, `savedEvents.eventTitle`, `savedEvents.eventStartAt`: lists show them without one extra read per row. Trade-off: if an event is edited, a saved copy can be out of date until the user opens it.
- `events.titleWords`: Firestore can't search inside text, but it can find documents whose array contains a word.
- `users.pendingCount`: rules can't count documents, so this counter enforces "at most 5 Pending" (requirement U4).

## 5. Queries and indexes

Each screen's query and the index it needs. Composite indexes are in [`firestore.indexes.json`](../firestore.indexes.json); single-field ones are automatic.

| Screen (requirement) | Query | Index |
|---|---|---|
| Home feed (E1) | `status == approved`, `startAt >= now`, order by `startAt` | status + startAt |
| Category filter (E2) | + `categoryId == x` | status + categoryId + startAt |
| Search (E3) | + `titleWords array-contains word` | status + titleWords + startAt |
| Review queue (R1) | `status == pending`, order by `createdAt` | status + createdAt |
| My submissions (U2) | `submittedBy == uid`, order by `createdAt` desc | submittedBy + createdAt desc |
| Saved tab (S1) | `users/{uid}/savedEvents` order by `eventStartAt` | automatic |

## 6. Seed data

- [`seed/categories.json`](../seed/categories.json): Academic, Career, Clubs, Culture, Religious, Sports, Tech.
- [`seed/campuses.json`](../seed/campuses.json): Nyarugenge, Gikondo, Remera, Huye, Rukara, Busogo, Nyagatare.
- [`seed/config.json`](../seed/config.json): an empty demo allow-list; the demo email is added in the console, never committed.

[`rules-tests/seed.js`](../rules-tests/seed.js) loads these files: `npm run seed:emulator` for the emulator, or `npm run seed -- <project-id>` for the real project (Step 7). Running it twice is safe. Its test is `rules-tests/seed.test.js`.

## 7. How this maps to code

| Collection | Dart class |
|---|---|
| `users` | `AppUser` + `UserRole` (`lib/data/models/app_user.dart`, `user_role.dart`) |
| `events` | `Event` + `EventStatus` + `EventRules` (`event.dart`, `event_status.dart`, `event_rules.dart`) |
| `categories` | `Category` |
| `campuses` | `Campus` |
| `savedEvents` | `SavedEvent` |
| email rule | `isUrEmail`, `isAllowedEmail` (`email_rule.dart`) |

The classes use plain Dart `DateTime`, so they and their tests need no Firebase package. The data layer converts dates to and from Firestore timestamps (`lib/data/firestore_convert.dart`).

| Repository (`lib/data/repositories/`) | Reads and writes |
|---|---|
| `AuthRepository` | Firebase Auth: sign up (UR email + 8-character password), sign in, verification, reset, sign out |
| `UserRepository` | `users/{uid}` |
| `EventRepository` | `events`, plus the author's `pendingCount` in the same batch |
| `SavedRepository` | `users/{uid}/savedEvents` |
| `CatalogRepository` | `categories`, `campuses` |

Every repository turns Firebase errors into a `DataFailure` with a plain-English message (`lib/data/data_failure.dart`).
