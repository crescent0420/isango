// Loads the starting data in ../seed/ into Firestore:
//   seed/categories.json -> categories/{id}
//   seed/campuses.json   -> campuses/{id}
//   seed/config.json     -> config/{docId}   (e.g. config/access)
//
// It uses the Firebase Admin SDK, which skips the security rules, so it is
// a developer tool only and never ships in the app.
//
// Emulator already running (npm run emulators):  npm run seed:local
// One-off emulator run (starts and stops it):     npm run seed:emulator
// Real project (Step 7): set GOOGLE_APPLICATION_CREDENTIALS to a service
// account key file kept OUTSIDE the repo, then: npm run seed -- <project-id>
//
// Running it twice is safe: each document is overwritten with the same data.

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { initializeApp, deleteApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { describeTarget, useEmulatorFlag } from './cli.js';

const seedDir = new URL('../seed/', import.meta.url);
const readJson = (name) => JSON.parse(readFileSync(new URL(name, seedDir), 'utf8'));

/** Writes every seed document with [db]. Returns how many were written. */
export async function seed(db) {
  const batch = db.batch();
  let count = 0;
  for (const [collection, file] of [['categories', 'categories.json'], ['campuses', 'campuses.json']]) {
    for (const { id, ...fields } of readJson(file)) {
      batch.set(db.collection(collection).doc(id), fields);
      count++;
    }
  }
  for (const [docId, fields] of Object.entries(readJson('config.json'))) {
    batch.set(db.collection('config').doc(docId), fields);
    count++;
  }
  await batch.commit();
  return count;
}

// Run from the command line: node seed.js <project-id> [--emulator]
if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const { positional } = useEmulatorFlag(process.argv.slice(2));
  const [projectId] = positional;
  if (!projectId) {
    console.error('Usage: node seed.js <project-id> [--emulator]');
    process.exit(1);
  }
  const app = initializeApp({ projectId });
  const count = await seed(getFirestore(app));
  console.log(`Wrote ${count} documents to ${describeTarget(projectId)}.`);
  await deleteApp(app);
}
