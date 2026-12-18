import { existsSync, readFileSync } from 'node:fs';
import { afterAll, beforeAll, describe, expect, test } from 'vitest';
import { initializeApp, deleteApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { seed } from './seed.js';
import { setRole } from './set-role.js';
import { verifyEmail } from './verify-email.js';
import {
  addSampleEvents, readSampleEvents, sampleEventDoc, SAMPLE_NOTE, titleWordsOf,
} from './sample-events.js';

// Runs inside `firebase emulators:exec`, which sets FIRESTORE_EMULATOR_HOST,
// so the Admin SDK talks to the emulator and never to a real project.
const app = initializeApp({ projectId: 'demo-isango' }, 'seed-test');
const db = getFirestore(app);

// Start from an empty database: the rules tests leave their own data behind.
beforeAll(async () => {
  const host = process.env.FIRESTORE_EMULATOR_HOST;
  const res = await fetch(
    `http://${host}/emulator/v1/projects/demo-isango/databases/(default)/documents`,
    { method: 'DELETE' },
  );
  expect(res.ok).toBe(true);
});

afterAll(() => deleteApp(app));

describe('seed script', () => {
  test('loads 7 categories, 7 campuses and config/access', async () => {
    expect(process.env.FIRESTORE_EMULATOR_HOST).toBeTruthy();
    expect(await seed(db)).toBe(15);

    const categories = await db.collection('categories').orderBy('sortOrder').get();
    expect(categories.docs.map((d) => d.id)).toEqual([
      'academic', 'career', 'clubs', 'culture', 'religious', 'sports', 'tech',
    ]);
    expect(categories.docs[0].data()).toEqual({
      name: 'Academic', iconKey: 'academic', active: true, sortOrder: 1,
    });

    const campuses = await db.collection('campuses').get();
    expect(campuses.size).toBe(7);
    expect(campuses.docs[0].data()).not.toHaveProperty('id');

    const access = await db.doc('config/access').get();
    expect(access.data()).toEqual({ allowedEmails: [] });
  });

  test('running it twice changes nothing', async () => {
    await seed(db);
    expect((await db.collection('categories').get()).size).toBe(7);
    expect((await db.collection('campuses').get()).size).toBe(7);
  });
});

describe('set-role script', () => {
  const auth = getAuth(app);

  test('makes a user an admin and back', async () => {
    const user = await auth.createUser({ email: 'boss@ur.ac.rw' });
    await db.doc(`users/${user.uid}`).set({ fullName: 'Boss', role: 'student' });

    await setRole(auth, db, 'boss@ur.ac.rw', 'admin');
    expect((await db.doc(`users/${user.uid}`).get()).data().role).toBe('admin');
    await setRole(auth, db, 'boss@ur.ac.rw', 'student');
    expect((await db.doc(`users/${user.uid}`).get()).data().role).toBe('student');
  });

  test('refuses unknown roles and accounts without a profile', async () => {
    await expect(setRole(auth, db, 'boss@ur.ac.rw', 'owner')).rejects.toThrow('Role must be');
    await auth.createUser({ email: 'new@ur.ac.rw' });
    await expect(setRole(auth, db, 'new@ur.ac.rw', 'admin')).rejects.toThrow('no profile');
  });
});

describe('verify-email script', () => {
  const auth = getAuth(app);

  test('marks the email as verified, and a second run changes nothing', async () => {
    const user = await auth.createUser({ email: 'stuck@ur.ac.rw' });
    expect(user.emailVerified).toBe(false);

    expect(await verifyEmail(auth, 'stuck@ur.ac.rw')).toBe(user.uid);
    expect((await auth.getUser(user.uid)).emailVerified).toBe(true);

    await verifyEmail(auth, 'stuck@ur.ac.rw');
    expect((await auth.getUser(user.uid)).emailVerified).toBe(true);
  });

  test('fails for an address with no account', async () => {
    await expect(verifyEmail(auth, 'nobody@ur.ac.rw')).rejects.toThrow();
  });
});

describe('sample-events script', () => {
  const baseUrl = 'https://demo-isango.web.app';
  const now = new Date('2026-12-18T10:00:00Z');
  const ids = (file) => JSON.parse(readFileSync(new URL(`../seed/${file}`, import.meta.url), 'utf8')).map((x) => x.id);

  test('writes 6 approved events with posters, starting after the run', async () => {
    expect(await addSampleEvents(db, { baseUrl, now })).toBe(6);
    const events = await db.collection('events').where('status', '==', 'approved').get();
    expect(events.size).toBe(6);
    for (const doc of events.docs) {
      const e = doc.data();
      expect(doc.id.startsWith('sample-')).toBe(true);
      expect(e.posterUrl).toMatch(/^https:\/\/demo-isango\.web\.app\/posters\/[a-z-]+\.jpg$/);
      expect(e.startAt.toDate().getTime()).toBeGreaterThan(now.getTime());
      expect(e.endAt.toDate().getTime()).toBeGreaterThan(e.startAt.toDate().getTime());
      expect(e.description.endsWith(SAMPLE_NOTE)).toBe(true);
    }
  });

  test('follows the same limits as the app and the rules', () => {
    const categories = ids('categories.json');
    const campuses = ids('campuses.json');
    for (const sample of readSampleEvents()) {
      const e = sampleEventDoc(sample, { baseUrl, now });
      expect(e.title.length).toBeGreaterThanOrEqual(5);
      expect(e.title.length).toBeLessThanOrEqual(100);
      expect(e.description.length).toBeGreaterThanOrEqual(20);
      expect(e.description.length).toBeLessThanOrEqual(2000);
      expect(e.venue.length).toBeGreaterThanOrEqual(2);
      expect(e.venue.length).toBeLessThanOrEqual(120);
      expect(e.organizerName.length).toBeGreaterThanOrEqual(2);
      expect(e.organizerName.length).toBeLessThanOrEqual(80);
      expect(e.posterUrl.length).toBeLessThanOrEqual(300);
      expect(categories).toContain(e.categoryId);
      expect(campuses).toContain(e.campusId);
      expect(e.titleWords).toEqual(titleWordsOf(e.title));
      // The poster file exists, so the link works once hosting is deployed.
      expect(existsSync(new URL(`../web/posters/${sample.poster}`, import.meta.url))).toBe(true);
    }
  });

  test('starts at the given Kigali hour', () => {
    const [first] = readSampleEvents();
    const e = sampleEventDoc(first, { baseUrl, now });
    // Kigali is UTC+2, so 09:00 there is 07:00 UTC.
    expect(e.startAt.getUTCHours()).toBe(first.startHour - 2);
  });

  test('running it again overwrites instead of adding', async () => {
    await addSampleEvents(db, { baseUrl, now });
    const sampleDocs = (await db.collection('events').get()).docs.filter((d) => d.id.startsWith('sample-'));
    expect(sampleDocs.length).toBe(6);
  });
});
