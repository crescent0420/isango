// Helpers for driving the Flutter web app from Playwright.
//
// Flutter draws the app on a canvas. With "semantics" switched on it also
// builds an accessibility tree (buttons, tabs, text boxes), which is what
// Playwright's getByRole() reads, the same way a screen reader does.
import { randomBytes } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { inflateSync } from 'node:zlib';
import { expect } from '@playwright/test';

/**
 * Opens the app and switches on Flutter's accessibility tree.
 *
 * E2E_FIREBASE_JS_DIR is for machines that cannot reach www.gstatic.com
 * (where the Firebase web SDK is downloaded from): it serves those files
 * from a local folder instead. CI does not need it.
 */
export async function openApp(page) {
  const localSdk = process.env.E2E_FIREBASE_JS_DIR;
  if (localSdk) {
    await page.route('https://www.gstatic.com/firebasejs/**', (route) =>
      route.fulfill({
        contentType: 'application/javascript',
        body: readFileSync(`${localSdk}/${route.request().url().split('/').pop()}`),
      }),
    );
    const version = JSON.parse(readFileSync(`${localSdk}/package.json`, 'utf8')).version;
    await page.addInitScript((v) => { window.flutterfire_web_sdk_version = v; }, version);
  }
  page.on('pageerror', (e) => console.log('page error:', e.message));
  await page.goto('/');
  const placeholder = page.locator('flt-semantics-placeholder');
  await placeholder.waitFor({ state: 'attached', timeout: 60_000 });
  await placeholder.evaluate((el) => el.click());
  await expect(page.getByRole('tab', { name: 'Home' })).toBeVisible();
}

/** The first button whose label contains [name]. */
export const button = (page, name) =>
  page.getByRole('button', { name, exact: false }).first();

/**
 * Clicks the text box number [index] on screen and types [text].
 *
 * Flutter moves keyboard focus to its own hidden editing box a moment after
 * the click. On a slow machine (like CI) the first letter can arrive before
 * that and get lost, so this checks the box and types again if needed.
 */
export async function typeInto(page, index, text) {
  const box = page.locator('flt-semantics input, flt-semantics textarea').nth(index);
  for (let attempt = 1; ; attempt++) {
    await box.click();
    await page.waitForTimeout(150 * attempt);
    await page.keyboard.press('ControlOrMeta+A');
    await page.keyboard.press('Backspace');
    await page.keyboard.type(text, { delay: 10 });
    try {
      await expect(box).toHaveValue(text, { timeout: 2_000 });
      return;
    } catch (error) {
      if (attempt === 3) throw error;
    }
  }
}

export async function openTab(page, name) {
  await page.getByRole('tab', { name }).click();
}

/** Waits until [check] (an async function) returns a truthy value. */
export async function eventually(check, timeout = 15_000) {
  const until = Date.now() + timeout;
  for (;;) {
    const value = await check();
    if (value) return value;
    if (Date.now() > until) throw new Error('Timed out waiting for the database');
    await new Promise((r) => setTimeout(r, 300));
  }
}

/**
 * A new random password for an emulator test account. It is made when the
 * tests start and never written down, so there is no real secret in the repo.
 */
export const randomTestPassword = () => randomBytes(12).toString('base64url');

/**
 * The colour [r, g, b] of one screen pixel. Flutter draws on a canvas, so
 * a picture can't be found in the page's HTML; a 1x1 screenshot can.
 * A 1x1 PNG has one row, so after unzipping, its bytes are simply:
 * filter type, then red, green, blue (no neighbours to undo filters with).
 */
export async function pixelAt(page, x, y) {
  const png = await page.screenshot({ clip: { x: Math.round(x), y: Math.round(y), width: 1, height: 1 } });
  const chunks = [];
  for (let i = 8; i < png.length; ) {
    const length = png.readUInt32BE(i);
    const type = png.toString('ascii', i + 4, i + 8);
    if (type === 'IDAT') chunks.push(png.subarray(i + 8, i + 8 + length));
    i += 12 + length;
  }
  const raw = inflateSync(Buffer.concat(chunks));
  return [raw[1], raw[2], raw[3]];
}
