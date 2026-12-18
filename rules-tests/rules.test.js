import { afterAll, beforeAll, beforeEach, describe, test } from 'vitest';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import {
  collection, deleteDoc, doc, getDoc, getDocs, query, serverTimestamp,
  setDoc, updateDoc, where, writeBatch, increment,
} from 'firebase/firestore';
import { as, createEnv, inDays, newEvent, seed, userDoc } from './helpers.js';

let env;
beforeAll(async () => { env = await createEnv(); });
afterAll(async () => { await env.cleanup(); });
beforeEach(async () => { await seed(env); });

// Submits a new event the way the app will: event + counter in one batch.
function submit(db, who, uid, id, data) {
  const batch = writeBatch(db);
  batch.set(doc(db, 'events', id), data);
  batch.update(doc(db, 'users', uid), {
    pendingCount: increment(1), counterEventId: id, updatedAt: serverTimestamp(),
  });
  return batch.commit();
}

// Moves an event out of Pending together with the author's counter.
function leavePending(db, id, authorUid, changes) {
  const batch = writeBatch(db);
  batch.update(doc(db, 'events', id), { ...changes, updatedAt: serverTimestamp() });
  batch.update(doc(db, 'users', authorUid), {
    pendingCount: increment(-1), counterEventId: id, updatedAt: serverTimestamp(),
  });
  return batch.commit();
}

describe('Read approved events (E1-E4): everyone', () => {
  test('guest reads an approved event and the approved feed', async () => {
    const db = as(env);
    await assertSucceeds(getDoc(doc(db, 'events/approved1')));
    await assertSucceeds(getDocs(query(collection(db, 'events'), where('status', '==', 'approved'))));
  });
  test('guest cannot list all events or read a pending one', async () => {
    const db = as(env);
    await assertFails(getDocs(collection(db, 'events')));
    await assertFails(getDoc(doc(db, 'events/pending1')));
  });
});

describe('Read non-public events (U2, R1): own or admin', () => {
  test('author reads own pending and rejected events', async () => {
    const db = as(env, 'student');
    await assertSucceeds(getDoc(doc(db, 'events/pending1')));
    await assertSucceeds(getDoc(doc(db, 'events/rejected1')));
    await assertSucceeds(getDocs(query(collection(db, 'events'), where('submittedBy', '==', 'student1'))));
  });
  test('another student cannot', async () => {
    await assertFails(getDoc(doc(as(env, 'student2'), 'events/pending1')));
  });
  test('admin reads the review queue', async () => {
    const db = as(env, 'admin');
    await assertSucceeds(getDocs(query(collection(db, 'events'), where('status', '==', 'pending'))));
  });
});

describe('Read categories and campuses: everyone', () => {
  test('guest reads both', async () => {
    const db = as(env);
    await assertSucceeds(getDocs(collection(db, 'categories')));
    await assertSucceeds(getDocs(collection(db, 'campuses')));
  });
});

describe('Create own profile at sign-up (A1)', () => {
  const fresh = () => ({ ...userDoc('unverified'), createdAt: serverTimestamp(), updatedAt: serverTimestamp() });

  test('a UR address can create its profile before verifying', async () => {
    await assertSucceeds(setDoc(doc(as(env, 'unverified'), 'users/newbie'), fresh()));
  });
  test('cannot make itself admin or start with a counter', async () => {
    const db = as(env, 'unverified');
    await assertFails(setDoc(doc(db, 'users/newbie'), { ...fresh(), role: 'admin' }));
    await assertFails(setDoc(doc(db, 'users/newbie'), { ...fresh(), pendingCount: 3 }));
  });
  test('cannot create someone else\'s profile', async () => {
    await assertFails(setDoc(doc(as(env, 'unverified'), 'users/student9'), fresh()));
  });
  test('a non-UR address is refused (Q1)', async () => {
    const data = { ...userDoc('outsider'), createdAt: serverTimestamp(), updatedAt: serverTimestamp() };
    await assertFails(setDoc(doc(as(env, 'outsider'), 'users/outsider'), data));
  });
  test('the allow-listed demo address is accepted, case-insensitively', async () => {
    await env.withSecurityRulesDisabled((ctx) => deleteDoc(doc(ctx.firestore(), 'users/demo1')));
    const data = { ...userDoc('demo'), createdAt: serverTimestamp(), updatedAt: serverTimestamp() };
    await assertSucceeds(setDoc(doc(as(env, 'demo'), 'users/demo1'), data));
  });
});

describe('Read and edit own profile (P1, P2)', () => {
  test('student reads and renames own profile, toggles reminders', async () => {
    const db = as(env, 'student');
    await assertSucceeds(getDoc(doc(db, 'users/student1')));
    await assertSucceeds(updateDoc(doc(db, 'users/student1'), {
      fullName: 'Student Renamed', remindersOn: false, updatedAt: serverTimestamp(),
    }));
  });
  test('cannot read or edit another profile', async () => {
    const db = as(env, 'student');
    await assertFails(getDoc(doc(db, 'users/student2')));
    await assertFails(updateDoc(doc(db, 'users/student2'), { fullName: 'Hacked', updatedAt: serverTimestamp() }));
  });
  test('cannot change own role (section 2) or counter directly', async () => {
    const db = as(env, 'student');
    await assertFails(updateDoc(doc(db, 'users/student1'), { role: 'admin', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(db, 'users/student1'), { pendingCount: 0, updatedAt: serverTimestamp() }));
  });
  test('admin cannot read profiles either (console only)', async () => {
    await assertFails(getDoc(doc(as(env, 'admin'), 'users/student1')));
  });
});

describe('Save and unsave events (S1)', () => {
  const saved = { eventTitle: 'Career Fair 2027', savedAt: serverTimestamp() };
  async function startAt() {
    let value;
    await env.withSecurityRulesDisabled(async (ctx) => {
      value = (await getDoc(doc(ctx.firestore(), 'events/approved1'))).data().startAt;
    });
    return value;
  }

  test('student saves an approved event, lists and removes it', async () => {
    const db = as(env, 'student2');
    const ref = doc(db, 'users/student2/savedEvents/approved1');
    await assertSucceeds(setDoc(ref, { ...saved, eventStartAt: await startAt() }));
    await assertSucceeds(getDocs(collection(db, 'users/student2/savedEvents')));
    await assertSucceeds(deleteDoc(ref));
  });
  test('cannot save a pending event or copy a wrong title', async () => {
    const db = as(env, 'student');
    await assertFails(setDoc(doc(db, 'users/student1/savedEvents/pending1'), { ...saved, eventStartAt: await startAt() }));
    await assertFails(setDoc(doc(db, 'users/student1/savedEvents/approved1'),
      { ...saved, eventTitle: 'Other', eventStartAt: await startAt() }));
  });
  test('unverified and guests cannot save; nobody touches another list', async () => {
    const start = await startAt();
    await assertFails(setDoc(doc(as(env, 'unverified'), 'users/newbie/savedEvents/approved1'), { ...saved, eventStartAt: start }));
    await assertFails(setDoc(doc(as(env), 'users/student1/savedEvents/approved1'), { ...saved, eventStartAt: start }));
    await assertFails(getDocs(collection(as(env, 'student2'), 'users/student1/savedEvents')));
  });
});

describe('Submit an event (U1, U4)', () => {
  test('verified student submits a Pending event with the counter', async () => {
    const db = as(env, 'student2');
    await assertSucceeds(submit(db, 'student2', 'student2', 'new1', newEvent('student2')));
  });
  test('the demo account can submit too', async () => {
    const db = as(env, 'demo');
    await assertSucceeds(submit(db, 'demo', 'demo1', 'new2', newEvent('demo')));
  });
  test('without the counter update it is refused', async () => {
    await assertFails(setDoc(doc(as(env, 'student2'), 'events/new1'), newEvent('student2')));
  });
  test('unverified, outsider and guest cannot submit', async () => {
    await assertFails(submit(as(env, 'unverified'), 'unverified', 'newbie', 'n1', newEvent('unverified')));
    await assertFails(setDoc(doc(as(env), 'events/n2'), newEvent('student2')));
  });
  test('cannot submit as approved, for someone else, or with a fake name', async () => {
    const db = as(env, 'student2');
    await assertFails(submit(db, 'student2', 'student2', 'n3', newEvent('student2', { status: 'approved' })));
    await assertFails(submit(db, 'student2', 'student2', 'n4', newEvent('student2', { submittedBy: 'student1' })));
    await assertFails(submit(db, 'student2', 'student2', 'n5', newEvent('student2', { submitterName: 'Someone Else' })));
  });
  test('field rules: past start, end before start, short title, http link', async () => {
    const db = as(env, 'student2');
    await assertFails(submit(db, 's', 'student2', 'n6', newEvent('student2', { startAt: inDays(-1), endAt: inDays(1) })));
    await assertFails(submit(db, 's', 'student2', 'n7', newEvent('student2', { endAt: inDays(9) })));
    await assertFails(submit(db, 's', 'student2', 'n8', newEvent('student2', { title: 'Hey' })));
    await assertFails(submit(db, 's', 'student2', 'n9', newEvent('student2', { registrationUrl: 'http://x.com' })));
    await assertSucceeds(submit(db, 's', 'student2', 'n10', newEvent('student2', { registrationUrl: 'https://forms.example.com/a' })));
  });
  test('poster link: optional, https only, at most 300 characters', async () => {
    const db = as(env, 'student2');
    await assertFails(submit(db, 's', 'student2', 'p1', newEvent('student2', { posterUrl: 'http://x.com/a.jpg' })));
    await assertFails(submit(db, 's', 'student2', 'p2', newEvent('student2', { posterUrl: `https://x.com/${'a'.repeat(300)}` })));
    await assertSucceeds(submit(db, 's', 'student2', 'p3', newEvent('student2', { posterUrl: 'https://i.imgur.com/a.jpg' })));
    await assertSucceeds(submit(db, 's', 'student2', 'p4', newEvent('student2', { posterUrl: null })));
  });
  test('inactive category or unknown campus is refused', async () => {
    const db = as(env, 'student2');
    await assertFails(submit(db, 's', 'student2', 'n11', newEvent('student2', { categoryId: 'old' })));
    await assertFails(submit(db, 's', 'student2', 'n12', newEvent('student2', { campusId: 'mars' })));
  });
  test('the 5th pending submission is still allowed', async () => {
    await seed(env, { studentPending: 4 });
    await assertSucceeds(submit(as(env, 'student'), 's', 'student1', 'n14', newEvent('student')));
  });
  test('a 6th pending submission is refused (max 5)', async () => {
    await seed(env, { studentPending: 5 });
    await assertFails(submit(as(env, 'student'), 's', 'student1', 'n13', newEvent('student')));
  });
});

describe('Edit or withdraw own submission while Pending (U3)', () => {
  test('author edits the title of a pending event', async () => {
    await assertSucceeds(updateDoc(doc(as(env, 'student'), 'events/pending1'), {
      title: 'Career Fair 2027 (updated)', titleWords: ['career', 'fair', '2027', 'updated'], updatedAt: serverTimestamp(),
    }));
  });
  test('author adds a poster to a pending event', async () => {
    await assertSucceeds(updateDoc(doc(as(env, 'student'), 'events/pending1'), {
      posterUrl: 'https://i.imgur.com/a.jpg', updatedAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(doc(as(env, 'student'), 'events/pending1'), {
      posterUrl: 'ftp://x.com/a.jpg', updatedAt: serverTimestamp(),
    }));
  });
  test('author withdraws with the counter going down', async () => {
    await assertSucceeds(leavePending(as(env, 'student'), 'pending1', 'student1', { status: 'withdrawn' }));
  });
  test('author cannot approve own event or edit after approval', async () => {
    const db = as(env, 'student');
    await assertFails(leavePending(db, 'pending1', 'student1', { status: 'approved' }));
    await assertFails(updateDoc(doc(db, 'events/approved1'), { title: 'Changed title', updatedAt: serverTimestamp() }));
  });
  test('another student cannot edit or withdraw it', async () => {
    const db = as(env, 'student2');
    await assertFails(updateDoc(doc(db, 'events/pending1'), { title: 'Hijacked title', updatedAt: serverTimestamp() }));
    await assertFails(leavePending(db, 'pending1', 'student1', { status: 'withdrawn' }));
  });
  test('a counter decrease without a matching event change is refused', async () => {
    const db = as(env, 'student');
    await assertFails(updateDoc(doc(db, 'users/student1'), {
      pendingCount: increment(-1), counterEventId: 'pending1', updatedAt: serverTimestamp(),
    }));
  });
});

describe('Approve and reject (R2, R3): admin only', () => {
  const review = (status, extra = {}) => ({ status, reviewedBy: 'admin1', reviewedAt: serverTimestamp(), ...extra });

  test('admin approves', async () => {
    await assertSucceeds(leavePending(as(env, 'admin'), 'pending1', 'student1', review('approved')));
  });
  test('admin rejects with a reason, not without', async () => {
    const db = as(env, 'admin');
    await assertFails(leavePending(db, 'pending1', 'student1', review('rejected')));
    await assertFails(leavePending(db, 'pending1', 'student1', review('rejected', { rejectionReason: 'No' })));
    await assertSucceeds(leavePending(db, 'pending1', 'student1', review('rejected', { rejectionReason: 'Date clashes with exams' })));
  });
  test('a student cannot approve someone else\'s event', async () => {
    await assertFails(leavePending(as(env, 'student2'), 'pending1', 'student1', review('approved', { reviewedBy: 'student2' })));
  });
  test('final statuses never move again (rule 2)', async () => {
    await assertFails(updateDoc(doc(as(env, 'admin'), 'events/rejected1'),
      { ...review('approved'), updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(as(env, 'admin'), 'events/approved1'),
      { ...review('pending'), updatedAt: serverTimestamp() }));
  });
});

describe('Unpublish (R4): admin only', () => {
  const unpublish = (by) => ({ status: 'unpublished', reviewedBy: by, reviewedAt: serverTimestamp(), updatedAt: serverTimestamp() });
  test('admin unpublishes an approved event', async () => {
    await assertSucceeds(updateDoc(doc(as(env, 'admin'), 'events/approved1'), unpublish('admin1')));
  });
  test('the author cannot', async () => {
    await assertFails(updateDoc(doc(as(env, 'student'), 'events/approved1'), unpublish('student1')));
  });
});

describe('Manage categories and campuses (R5): admin only', () => {
  const category = { name: 'Health', iconKey: 'health', active: true, sortOrder: 8 };
  test('admin adds a category and a campus', async () => {
    const db = as(env, 'admin');
    await assertSucceeds(setDoc(doc(db, 'categories/health'), category));
    await assertSucceeds(setDoc(doc(db, 'campuses/rusizi'), { name: 'Rusizi', active: true, sortOrder: 8 }));
  });
  test('a student cannot', async () => {
    await assertFails(setDoc(doc(as(env, 'student'), 'categories/health'), category));
  });
  test('admin cannot add unknown fields', async () => {
    await assertFails(setDoc(doc(as(env, 'admin'), 'categories/health'), { ...category, color: 'red' }));
  });
});

describe('Delete anything (rule 5) and config: nobody', () => {
  test('even an admin cannot delete events, categories or users', async () => {
    const db = as(env, 'admin');
    await assertFails(deleteDoc(doc(db, 'events/approved1')));
    await assertFails(deleteDoc(doc(db, 'categories/career')));
    await assertFails(deleteDoc(doc(db, 'users/student1')));
  });
  test('config is invisible to every client', async () => {
    await assertFails(getDoc(doc(as(env, 'admin'), 'config/access')));
    await assertFails(setDoc(doc(as(env, 'admin'), 'config/access'), { allowedEmails: ['x@gmail.com'] }));
  });
});
