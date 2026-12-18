// One story through the real app, in order (requirement IDs in brackets):
// a guest browses, a student signs up and submits, an admin approves.
import { test, expect } from '@playwright/test';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { adminApp } from './global-setup.js';
import {
  button,
  eventually,
  openApp,
  openTab,
  pixelAt,
  randomTestPassword,
  typeInto,
} from './helpers.js';

test.describe.configure({ mode: 'serial' });

// When a test fails, print what was on screen and the browser's errors, so
// the CI log shows why without downloading the report.
test.beforeEach(async ({ page }, testInfo) => {
  const logs = [];
  page.on('console', (m) => {
    if (m.type() === 'error' || m.type() === 'warning') logs.push(`${m.type()}: ${m.text()}`);
  });
  page.__logs = logs;
});
test.afterEach(async ({ page }, testInfo) => {
  if (testInfo.status === testInfo.expectedStatus) return;
  console.log('--- screen when it failed ---');
  console.log(await page.locator('body').ariaSnapshot().catch((e) => String(e)));
  console.log('--- browser errors ---');
  console.log((page.__logs ?? []).slice(-20).join('\n') || '(none)');
});

const app = adminApp('spec');
const db = getFirestore(app);
const auth = getAuth(app);

// A new student for every run, with a password made for this run only.
const student = {
  name: 'Eric Niyonzima',
  email: `e2e-${Date.now()}@stud.ur.ac.rw`,
  password: randomTestPassword(),
};
const newEventTitle = 'Robotics Club Open Day';

// Served by a second local server (port 8001, see playwright.config.js).
// It is another origin and sends no CORS header, like most image hosts.
const posterUrl = 'http://127.0.0.1:8001/football.png';

test('a guest sees approved events only, and can open one (E1, E4)', async ({ page }) => {
  await openApp(page);
  await expect(button(page, 'AI and Machine Learning Talk')).toBeVisible();
  await expect(button(page, 'Inter-Campus Football Final')).toBeVisible();
  await expect(page.getByText('Kinyarwanda Poetry Night')).toHaveCount(0);

  // The football event's poster shows even though its host sends no CORS
  // header. First prove the browser really refuses to share its bytes...
  const blocked = await page.evaluate((url) =>
    fetch(url).then(() => 'readable', () => 'blocked'), posterUrl);
  expect(blocked).toBe('blocked');
  // ...then check the card shows the red poster, not the category panel.
  const card = await button(page, 'Inter-Campus Football Final').boundingBox();
  await expect
    .poll(async () => {
      const [r, g, b] = await pixelAt(page, card.x + card.width / 2, card.y + 40);
      return r > 150 && g < 80 && b < 80;
    })
    .toBe(true);

  await button(page, 'AI and Machine Learning Talk').click();
  await expect(button(page, 'Sign in to save')).toBeVisible();
});

test('a student signs up, verifies, saves and submits (A1, A2, S1, U1, U2)', async ({ page }) => {
  await openApp(page);
  await openTab(page, 'Settings');
  await button(page, 'Sign in').click();
  await button(page, 'Sign Up').click();
  await typeInto(page, 0, student.name);
  await typeInto(page, 1, student.email);
  await typeInto(page, 2, student.password);
  await typeInto(page, 3, student.password);
  await button(page, 'Create Account').click();

  // A1: account and student profile exist.
  await expect(page.getByText(student.email, { exact: false }).first()).toBeVisible();
  const user = await eventually(() => auth.getUserByEmail(student.email).catch(() => null));
  const profile = await eventually(async () => (await db.doc(`users/${user.uid}`).get()).data());
  expect(profile.role).toBe('student');
  expect(profile.fullName).toBe(student.name);

  // A2: the emulator marks the email verified (as if the link was opened).
  await auth.updateUser(user.uid, { emailVerified: true });
  await button(page, "I've verified").click();
  await expect(page.getByRole('tab', { name: 'Home' })).toBeVisible();

  // S1: save an event, then find it in Saved.
  await openTab(page, 'Home');
  await button(page, 'AI and Machine Learning Talk').click();
  await button(page, 'Save event').click();
  await eventually(async () => (await db.doc(`users/${user.uid}/savedEvents/ai-talk`).get()).exists);
  await button(page, 'Back').click();
  await openTab(page, 'Saved');
  await expect(button(page, 'AI and Machine Learning Talk')).toBeVisible();

  // U1: submit an event; it waits as Pending.
  await openTab(page, 'Submit');
  await button(page, 'Submit a new event').click();
  await typeInto(page, 0, newEventTitle);
  await button(page, 'Category').click();
  await page.getByRole('menuitem', { name: 'Tech' }).or(page.getByRole('button', { name: 'Tech' })).first().click();
  await button(page, 'Campus').click();
  await page.getByRole('menuitem', { name: 'Huye' }).or(page.getByRole('button', { name: 'Huye' })).first().click();
  await typeInto(page, 1, 'Science Block');
  // The date and time pickers open on sensible defaults: accept them.
  for (const field of ['Starts', 'Ends']) {
    await button(page, field).click();
    await button(page, 'OK').click();
    await button(page, 'OK').click();
  }
  await typeInto(page, 2, 'UR Robotics Club');
  await typeInto(page, 3, 'Come and see the robots our club built this term. Everyone is welcome.');
  await button(page, 'Submit for review').click();

  const mine = await eventually(async () => {
    const snap = await db.collection('events').where('submittedBy', '==', user.uid).get();
    return snap.empty ? null : snap.docs[0].data();
  });
  expect(mine.title).toBe(newEventTitle);
  expect(mine.status).toBe('pending');
  expect((await db.doc(`users/${user.uid}`).get()).data().pendingCount).toBe(1);
  // Its card in "My submissions" says it waits for review.
  await expect(
    page.getByRole('group', { name: new RegExp(`${newEventTitle}.*Pending review`) }),
  ).toBeVisible();
});

test('an admin approves the submission and it reaches the feed (R1, R2)', async ({ page }) => {
  await openApp(page);
  await openTab(page, 'Settings');
  await button(page, 'Sign in').click();
  await typeInto(page, 0, process.env.E2E_ADMIN_EMAIL);
  await typeInto(page, 1, process.env.E2E_ADMIN_PASSWORD);
  await page.getByRole('button', { name: 'Sign In', exact: true }).click();

  await openTab(page, 'Review');
  // Each review card is a group named after its event.
  const card = page.getByRole('group', { name: new RegExp(newEventTitle) });
  await expect(card).toBeVisible();
  const approve = card.getByRole('button', { name: 'Approve' });
  await approve.click();

  const approved = await eventually(async () => {
    const snap = await db.collection('events').where('title', '==', newEventTitle).get();
    const data = snap.docs[0].data();
    return data.status === 'approved' ? data : null;
  });
  const admin = await auth.getUserByEmail(process.env.E2E_ADMIN_EMAIL);
  expect(approved.reviewedBy).toBe(admin.uid);
  // The other pending event was left alone.
  expect((await db.doc('events/poetry').get()).data().status).toBe('pending');

  await openTab(page, 'Home');
  await expect(button(page, newEventTitle)).toBeVisible();
});
