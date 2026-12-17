// Small helpers shared by the command-line scripts (seed.js, set-role.js).

/**
 * Handles the `--emulator` flag: points the Admin SDK at the local
 * emulators (unless already set, e.g. by `firebase emulators:exec`).
 * Works the same on Windows, macOS and Linux.
 */
export function useEmulatorFlag(args) {
  const emulator = args.includes('--emulator');
  if (emulator) {
    process.env.FIRESTORE_EMULATOR_HOST ??= '127.0.0.1:8080';
    process.env.FIREBASE_AUTH_EMULATOR_HOST ??= '127.0.0.1:9099';
  }
  return { emulator, positional: args.filter((a) => !a.startsWith('--')) };
}

/** Says clearly whether a script is about to touch a real project. */
export function describeTarget(projectId) {
  return process.env.FIRESTORE_EMULATOR_HOST
    ? `the emulator at ${process.env.FIRESTORE_EMULATOR_HOST}`
    : `the REAL project "${projectId}"`;
}
