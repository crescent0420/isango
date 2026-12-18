// The sample events (rules-tests/sample-events.js) on a laptop-sized
// window: their posters load from the app's own address, and the feed
// stays in a centred column instead of stretching across the screen.
import { test, expect } from '@playwright/test';
import { getFirestore } from 'firebase-admin/firestore';
import { deleteApp } from 'firebase-admin/app';
import { adminApp } from './global-setup.js';
import { addSampleEvents } from '../rules-tests/sample-events.js';
import { button, openApp, pixelAt } from './helpers.js';

test.use({ viewport: { width: 1280, height: 800 } });

test('sample events show their posters in a centred column', async ({ page }) => {
  const app = adminApp('samples');
  // The web server serves build/web, which holds web/posters/.
  await addSampleEvents(getFirestore(app), { baseUrl: 'http://127.0.0.1:8000' });
  await deleteApp(app);

  await openApp(page);
  const card = button(page, 'Tech Career Fair 2027');
  await expect(card).toBeVisible();

  // The column is 760 px wide and centred in the 1280 px window.
  const box = await card.boundingBox();
  expect(box.width).toBeLessThanOrEqual(760);
  expect(box.x).toBeGreaterThanOrEqual((1280 - 760) / 2);

  // The poster (dark teal) is drawn, not the pale category panel.
  await expect
    .poll(async () => {
      const [r, g, b] = await pixelAt(page, box.x + 20, box.y + 20);
      return r + g + b < 400;
    })
    .toBe(true);

  await page.screenshot({ path: 'test-results/wide-screen.png' });
});
