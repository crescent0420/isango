// Runs once before the tests: empties the emulators and loads test data.
import { initializeApp, deleteApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import { readFileSync } from 'node:fs';
import { randomTestPassword } from './helpers.js';

export const projectId = 'demo-isango';
const firestoreHost = '127.0.0.1:8080';
const authHost = '127.0.0.1:9099';

/** Admin SDK pointed at the emulators (it never reaches a real project). */
export function adminApp(name = 'e2e') {
  process.env.FIRESTORE_EMULATOR_HOST = firestoreHost;
  process.env.FIREBASE_AUTH_EMULATOR_HOST = authHost;
  return initializeApp({ projectId }, name);
}

const readSeed = (file) =>
  JSON.parse(readFileSync(new URL(`../seed/${file}`, import.meta.url), 'utf8'));

/** A start time [days] from now at [hour]:00 Kigali time (UTC+2). */
function startIn(days, hour) {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + days);
  d.setUTCHours(hour - 2, 0, 0, 0);
  return d;
}

function event(title, categoryId, campusId, days, hour, status, by) {
  const start = startIn(days, hour);
  return {
    title,
    titleWords: [...new Set(title.toLowerCase().match(/[\p{L}\p{N}]{2,}/gu))].slice(0, 20),
    description: `${title}: open to all UR students. Bring your student card.`,
    categoryId,
    campusId,
    venue: 'Main Auditorium',
    startAt: Timestamp.fromDate(start),
    endAt: Timestamp.fromDate(new Date(start.getTime() + 2 * 3600_000)),
    organizerName: 'UR Student Guild',
    registrationUrl: null,
    status,
    submittedBy: by,
    submitterName: 'Aline Uwase',
    reviewedBy: null,
    reviewedAt: null,
    rejectionReason: null,
    createdAt: Timestamp.now(),
    updatedAt: Timestamp.now(),
  };
}

export default async function globalSetup() {
  // 1. Empty both emulators (these endpoints exist only on the emulators).
  for (const url of [
    `http://${firestoreHost}/emulator/v1/projects/${projectId}/databases/(default)/documents`,
    `http://${authHost}/emulator/v1/projects/${projectId}/accounts`,
  ]) {
    const res = await fetch(url, { method: 'DELETE' });
    if (!res.ok) throw new Error(`Is the emulator running? DELETE ${url} -> ${res.status}`);
  }

  const app = adminApp('setup');
  const db = getFirestore(app);
  const auth = getAuth(app);

  // 2. Categories and campuses, the same files the real project uses.
  for (const [collection, file] of [['categories', 'categories.json'], ['campuses', 'campuses.json']]) {
    for (const { id, ...fields } of readSeed(file)) {
      await db.collection(collection).doc(id).set(fields);
    }
  }

  // 3. An admin with a random password for this run only (never saved).
  const adminPassword = randomTestPassword();
  const admin = await auth.createUser({
    email: 'admin@ur.ac.rw',
    password: adminPassword,
    displayName: 'Campus Admin',
    emailVerified: true,
  });
  await db.doc(`users/${admin.uid}`).set({
    fullName: 'Campus Admin',
    email: 'admin@ur.ac.rw',
    role: 'admin',
    remindersOn: false,
    pendingCount: 0,
    createdAt: Timestamp.now(),
    updatedAt: Timestamp.now(),
  });

  // 4. Events: two approved, one pending (guests must not see it).
  await db.collection('events').doc('ai-talk')
    .set(event('AI and Machine Learning Talk', 'tech', 'nyarugenge', 2, 14, 'approved', 'seed'));
  await db.collection('events').doc('football').set({
    ...event('Inter-Campus Football Final', 'sports', 'huye', 5, 15, 'approved', 'seed'),
    // A red 8x8 image from e2e/posters, served from another origin with no
    // CORS header (see playwright.config.js). Written with the Admin SDK, so
    // the rules' https-only check doesn't apply to this local test link.
    posterUrl: 'http://127.0.0.1:8001/football.png',
  });
  await db.collection('events').doc('poetry')
    .set(event('Kinyarwanda Poetry Night', 'culture', 'remera', 4, 18, 'pending', 'seed'));

  await deleteApp(app);
  // Workers read these (Playwright passes the environment on).
  process.env.E2E_ADMIN_EMAIL = 'admin@ur.ac.rw';
  process.env.E2E_ADMIN_PASSWORD = adminPassword;
}
