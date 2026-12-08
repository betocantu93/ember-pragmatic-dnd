import { chromium } from '@playwright/test';
const [,, ...paths] = process.argv;
const browser = await chromium.launch({ executablePath: '/opt/pw-browsers/chromium-1243/chrome-linux64/chrome' });
const page = await browser.newPage({ viewport: { width: 1000, height: 800 } });
const errors = [];
page.on('console', (m) => { if (m.type() === 'error' || m.type() === 'warning') errors.push(`[${m.type()}] ${m.text()}`); });
page.on('pageerror', (e) => errors.push(`[pageerror] ${e.message}`));
for (const p of paths) {
  errors.length = 0;
  await page.goto(`http://localhost:4313/examples/${p}`);
  await page.waitForSelector('[data-example-ready]', { state: 'attached', timeout: 15000 }).catch(() => errors.push('not ready'));
  await page.waitForTimeout(500);
  const file = `/tmp/claude-0/s/827331316719/scratchpad/ports-4313/${p.replace('/', '__')}.png`;
  await page.screenshot({ path: file, fullPage: true });
  console.log(p, '->', file, errors.length ? errors.join('\n  ') : 'no errors');
}
await browser.close();
