// Adds the sample events in ../seed/sample-events.json, so a visitor to the
// live app sees a feed with real-looking events and posters instead of an
// almost empty list.
//
// - Each event is approved and starts `daysFromNow` days after the run, at
//   `startHour`:00 Kigali time, so running it again moves them forward.
// - The posters are files in web/posters/, served by Firebase Hosting from
//   the app's own address (tool/make_posters.py draws them).
// - Every description ends with a note that it is a sample, so nobody
//   mistakes it for a real university event.
// - Running it twice is safe: the same document ids are overwritten.
//
// Emulator:      node sample-events.js demo-isango --emulator
// Real project:  node sample-events.js isango-app-3d075
//                (with GOOGLE_APPLICATION_CREDENTIALS, see seed.js)

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { initializeApp, deleteApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { describeTarget, useEmulatorFlag } from './cli.js';

export const SAMPLE_NOTE = 'Sample event added to show how Isango works.';
export const SAMPLE_AUTHOR = 'isango-samples';
const KIGALI_OFFSET_HOURS = 2; // UTC+2, no daylight saving

export const readSampleEvents = () =>
  JSON.parse(readFileSync(new URL('../seed/sample-events.json', import.meta.url), 'utf8'));

/** The same words the app stores for search (lib/data/models/event.dart). */
export function titleWordsOf(title) {
  return [...new Set(title.toLowerCase().match(/[\p{L}\p{N}]{2,}/gu) ?? [])].slice(0, 20);
}

/**
 * Builds the Firestore document of one sample event. Dates are plain JS
 * Dates: Firestore stores them as Timestamps, and this way the script works
 * with any copy of firebase-admin (the e2e tests have their own).
 */
export function sampleEventDoc(sample, { baseUrl, now }) {
  const start = new Date(now);
  start.setUTCDate(start.getUTCDate() + sample.daysFromNow);
  start.setUTCHours(sample.startHour - KIGALI_OFFSET_HOURS, 0, 0, 0);
  const end = new Date(start.getTime() + sample.hours * 3600_000);
  return {
    title: sample.title,
    titleWords: titleWordsOf(sample.title),
    description: `${sample.description}\n\n${SAMPLE_NOTE}`,
    categoryId: sample.categoryId,
    campusId: sample.campusId,
    venue: sample.venue,
    startAt: start,
    endAt: end,
    organizerName: sample.organizerName,
    registrationUrl: null,
    posterUrl: `${baseUrl}/posters/${sample.poster}`,
    status: 'approved',
    submittedBy: SAMPLE_AUTHOR,
    submitterName: 'Isango team',
    reviewedBy: SAMPLE_AUTHOR,
    reviewedAt: now,
    rejectionReason: null,
    createdAt: now,
    updatedAt: now,
  };
}

/** Writes every sample event with [db]. Returns how many were written. */
export async function addSampleEvents(db, { baseUrl, now = new Date() }) {
  const batch = db.batch();
  const samples = readSampleEvents();
  for (const sample of samples) {
    batch.set(db.collection('events').doc(sample.id), sampleEventDoc(sample, { baseUrl, now }));
  }
  await batch.commit();
  return samples.length;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const { positional } = useEmulatorFlag(process.argv.slice(2));
  const [projectId] = positional;
  if (!projectId) {
    console.error('Usage: node sample-events.js <project-id> [--emulator]');
    process.exit(1);
  }
  const app = initializeApp({ projectId });
  const baseUrl = `https://${projectId}.web.app`;
  const count = await addSampleEvents(getFirestore(app), { baseUrl });
  console.log(`Wrote ${count} sample events to ${describeTarget(projectId)}.`);
  await deleteApp(app);
}
