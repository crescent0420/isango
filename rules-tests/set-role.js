// Makes a user an admin (or back to a student): sets `role` in users/{uid}.
//
// Nobody can do this from the app: the security rules refuse any change to
// `role`. This script uses the Admin SDK, which skips the rules, so it is a
// developer tool only. In the real project you can also edit the field by
// hand in the Firebase console.
//
// Emulator:      npm run role:local -- admin you@ur.ac.rw
// Real project:  node set-role.js <project-id> admin you@ur.ac.rw
//                (with GOOGLE_APPLICATION_CREDENTIALS, see seed.js)

import { fileURLToPath } from 'node:url';
import { initializeApp, deleteApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { describeTarget, useEmulatorFlag } from './cli.js';

const ROLES = ['student', 'admin'];

/** Sets the role of the account with [email]. Returns its uid. */
export async function setRole(auth, db, email, role) {
  if (!ROLES.includes(role)) {
    throw new Error(`Role must be one of: ${ROLES.join(', ')}`);
  }
  const user = await auth.getUserByEmail(email);
  const profile = db.doc(`users/${user.uid}`);
  if (!(await profile.get()).exists) {
    throw new Error(`${email} has no profile yet: sign in to the app once first.`);
  }
  await profile.update({ role, updatedAt: FieldValue.serverTimestamp() });
  return user.uid;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const { positional } = useEmulatorFlag(process.argv.slice(2));
  const [projectId, role, email] = positional;
  if (!projectId || !role || !email) {
    console.error('Usage: node set-role.js <project-id> <student|admin> <email> [--emulator]');
    process.exit(1);
  }
  const app = initializeApp({ projectId });
  try {
    await setRole(getAuth(app), getFirestore(app), email, role);
    console.log(`${email} is now ${role} in ${describeTarget(projectId)}.`);
  } catch (e) {
    console.error(e.message);
    process.exitCode = 1;
  } finally {
    await deleteApp(app);
  }
}
