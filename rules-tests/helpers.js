import { readFileSync } from 'node:fs';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, setDoc, serverTimestamp, Timestamp } from 'firebase/firestore';

export const PROJECT_ID = 'demo-isango';

// The people in the tests, one per row of the permission matrix.
export const PEOPLE = {
  student: { uid: 'student1', email: 'student.one@stud.ur.ac.rw', email_verified: true },
  student2: { uid: 'student2', email: 'student.two@ur.ac.rw', email_verified: true },
  admin: { uid: 'admin1', email: 'admin@ur.ac.rw', email_verified: true },
  unverified: { uid: 'newbie', email: 'new@stud.ur.ac.rw', email_verified: false },
  outsider: { uid: 'outsider', email: 'someone@gmail.com', email_verified: true },
  demo: { uid: 'demo1', email: 'Recruiter.Demo@gmail.com', email_verified: true },
};

export async function createEnv() {
  return initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
}

export function as(env, who) {
  if (!who) return env.unauthenticatedContext().firestore();
  const { uid, email, email_verified } = PEOPLE[who];
  return env.authenticatedContext(uid, { email, email_verified }).firestore();
}

export const inDays = (days) => Timestamp.fromMillis(Date.now() + days * 86400000);

export function userDoc(who, extra = {}) {
  const person = PEOPLE[who];
  const now = Timestamp.now();
  return {
    fullName: `${who} name`,
    email: person.email.toLowerCase(),
    role: who === 'admin' ? 'admin' : 'student',
    remindersOn: true,
    pendingCount: 0,
    createdAt: now,
    updatedAt: now,
    ...extra,
  };
}

/** A valid event as the author would send it on create. */
export function newEvent(authorWho, extra = {}) {
  return {
    title: 'Career Fair 2027',
    titleWords: ['career', 'fair', '2027'],
    description: 'Meet employers from Kigali and bring your CV along.',
    categoryId: 'career',
    campusId: 'huye',
    venue: 'Main Hall',
    startAt: inDays(10),
    endAt: inDays(10.1),
    organizerName: 'UR Career Office',
    registrationUrl: null,
    status: 'pending',
    submittedBy: PEOPLE[authorWho].uid,
    submitterName: `${authorWho} name`,
    reviewedBy: null,
    reviewedAt: null,
    rejectionReason: null,
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...extra,
  };
}

/** Stored event (as if created earlier), written with rules off. */
export function storedEvent(authorWho, status, extra = {}) {
  const now = Timestamp.now();
  return { ...newEvent(authorWho), status, createdAt: now, updatedAt: now, ...extra };
}

/** Data every test starts from. */
export async function seed(env, { studentPending = 1 } = {}) {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'config/access'), { allowedEmails: ['recruiter.demo@gmail.com'] });
    await setDoc(doc(db, 'categories/career'), { name: 'Career', iconKey: 'career', active: true, sortOrder: 2 });
    await setDoc(doc(db, 'categories/old'), { name: 'Old', iconKey: 'old', active: false, sortOrder: 9 });
    await setDoc(doc(db, 'campuses/huye'), { name: 'Huye', active: true, sortOrder: 4 });
    await setDoc(doc(db, 'users/student1'), userDoc('student', { pendingCount: studentPending }));
    await setDoc(doc(db, 'users/student2'), userDoc('student2'));
    await setDoc(doc(db, 'users/admin1'), userDoc('admin'));
    await setDoc(doc(db, 'users/demo1'), userDoc('demo'));
    await setDoc(doc(db, 'events/approved1'), storedEvent('student', 'approved'));
    await setDoc(doc(db, 'events/pending1'), storedEvent('student', 'pending'));
    await setDoc(doc(db, 'events/rejected1'), storedEvent('student', 'rejected', { rejectionReason: 'Clashes with exams' }));
  });
}
