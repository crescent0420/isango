import { afterAll, beforeAll, describe, expect, test } from 'vitest';
import { initializeApp, deleteApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { seed } from './seed.js';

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
