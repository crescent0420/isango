// End-to-end tests for Isango (Step 6).
//
// They open the real web build (../build/web) in Chromium and use the
// Firebase emulators (auth 9099, firestore 8080), so no real Firebase
// project or account is touched.
//
// Run locally (see docs/testing.md):
//   flutter build web --release        (from the repo root)
//   cd e2e && npm ci && npx playwright install chromium
//   npm run test:emulators              (starts and stops the emulators)
import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: '.',
  testMatch: '*.spec.js',
  // The tests share one emulator database and run as one story, in order.
  fullyParallel: false,
  workers: 1,
  timeout: 90_000,
  expect: { timeout: 15_000 },
  retries: process.env.CI ? 1 : 0,
  reporter: process.env.CI ? [['list'], ['html', { open: 'never' }]] : 'list',
  globalSetup: './global-setup.js',
  use: {
    baseURL: 'http://127.0.0.1:8000',
    // Phone-sized window, like a student's phone.
    viewport: { width: 400, height: 860 },
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
    launchOptions: process.env.PW_CHROMIUM_PATH
      ? { executablePath: process.env.PW_CHROMIUM_PATH }
      : {},
  },
  webServer: [
    {
      // A plain static server for the Flutter web build.
      command: 'python3 -m http.server 8000 --bind 127.0.0.1 --directory ../build/web',
      url: 'http://127.0.0.1:8000',
      reuseExistingServer: !process.env.CI,
    },
    {
      // A second site for event posters. Another port is another origin,
      // and python's server sends no CORS header, like most image hosts.
      command: 'python3 -m http.server 8001 --bind 127.0.0.1 --directory posters',
      url: 'http://127.0.0.1:8001/football.png',
      reuseExistingServer: !process.env.CI,
    },
  ],
});
