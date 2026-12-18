// Marks an account's email address as verified, without the email link.
//
// Why: Firebase sends the verification link from a firebaseapp.com address,
// and some mail servers (the university's Outlook among them) drop it.
// The account owner can then never get past "Verify your email".
// An admin who has checked who owns the address can confirm it here instead.
//
// This uses the Admin SDK, so it is a developer tool only, like set-role.js.
//
// Emulator:      npm run verify:local -- you@ur.ac.rw
// Real project:  node verify-email.js <project-id> you@ur.ac.rw
//                (with GOOGLE_APPLICATION_CREDENTIALS, see seed.js)

import { fileURLToPath } from 'node:url';
import { initializeApp, deleteApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { describeTarget, useEmulatorFlag } from './cli.js';

/** Sets emailVerified on the account with [email]. Returns its uid. */
export async function verifyEmail(auth, email) {
  const user = await auth.getUserByEmail(email);
  if (!user.emailVerified) {
    await auth.updateUser(user.uid, { emailVerified: true });
  }
  return user.uid;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const { positional } = useEmulatorFlag(process.argv.slice(2));
  const [projectId, email] = positional;
  if (!projectId || !email) {
    console.error('Usage: node verify-email.js <project-id> <email> [--emulator]');
    process.exit(1);
  }
  const app = initializeApp({ projectId });
  try {
    await verifyEmail(getAuth(app), email);
    console.log(`${email} is now verified in ${describeTarget(projectId)}.`);
  } catch (e) {
    console.error(e.message);
    process.exitCode = 1;
  } finally {
    await deleteApp(app);
  }
}
