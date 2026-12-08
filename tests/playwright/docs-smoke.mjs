// Loads every page of the built docs site and fails on: page errors, console errors, failed
// requests, broken images, a demo that rendered nothing or errored, a page without a <title> or
// meta description. The docs build alone can't catch a demo that crashes at runtime.
//
//   pnpm build && DOCS_BASE=/ember-pragmatic-dnd/ pnpm docs:build
//   node tests/playwright/docs-smoke.mjs [base=/ember-pragmatic-dnd/]
import { chromium } from '@playwright/test';
import { createServer } from 'node:http';
import { readFile, readdir } from 'node:fs/promises';
import { extname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const dist = resolve(fileURLToPath(import.meta.url), '../../../docs/.vitepress/dist');
const base = process.argv.find((a) => a.startsWith('base='))?.slice(5) ?? process.env.DOCS_BASE ?? '/';
const types = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.css': 'text/css',
  '.svg': 'image/svg+xml',
  '.json': 'application/json',
  '.woff2': 'font/woff2',
  '.webp': 'image/webp',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
};

const server = createServer(async (req, res) => {
  const path = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  if (!path.startsWith(base)) return res.writeHead(404).end();
  const rel = path.slice(base.length);
  let file = join(dist, rel);
  if (rel === '' || rel.endsWith('/')) file = join(file, 'index.html');
  else if (!extname(file)) file += '.html'; // cleanUrls
  try {
    const body = await readFile(file);
    res.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' }).end(body);
  } catch {
    res.writeHead(404).end();
  }
});
await new Promise((r) => server.listen(0, r));
const origin = `http://localhost:${server.address().port}`;

async function htmlPages(dir) {
  const out = [];
  for (const entry of await readdir(dir, { withFileTypes: true })) {
    const full = join(dir, entry.name);
    if (entry.isDirectory()) out.push(...(await htmlPages(full)));
    else if (entry.name.endsWith('.html') && entry.name !== '404.html') out.push(relative(dist, full));
  }
  return out.sort();
}

const browser = await chromium.launch(
  process.env.PLAYWRIGHT_CHROMIUM_PATH ? { executablePath: process.env.PLAYWRIGHT_CHROMIUM_PATH } : {},
);
const page = await browser.newPage({ viewport: { width: 1280, height: 900 } });
const problems = [];
let current = '';
page.on('pageerror', (e) => problems.push(`${current}: ${e.message}`));
// Chromium sometimes requests /favicon.ico at the server root by itself (the site's icon is
// <base>favicon.svg): that request is the browser's, not the page's.
const browserOwn = (url) => new URL(url).pathname === '/favicon.ico';
page.on('console', (m) => {
  if (m.type() !== 'error' || browserOwn(m.location().url || 'http://x/')) return;
  problems.push(`${current}: console: ${m.text()}`);
});
page.on('response', (r) => {
  if (r.status() >= 400 && !browserOwn(r.url())) problems.push(`${current}: ${r.status()} ${r.url()}`);
});

let demos = 0;
const pages = await htmlPages(dist);
for (const path of pages) {
  current = path;
  await page.goto(`${origin}${base}${path.replace(/(index)?\.html$/, '')}`, { waitUntil: 'networkidle' });

  const title = await page.title();
  const description = await page.locator('meta[name="description"]').getAttribute('content');
  if (!title.trim()) problems.push(`${path}: no <title>`);
  if (!description?.trim()) problems.push(`${path}: no meta description`);

  const count = await page.locator('.ember-demo').count();
  for (let i = 0; i < count; i++) {
    const demo = page.locator('.ember-demo').nth(i);
    await demo.scrollIntoViewIfNeeded();
    try {
      await demo.locator('.ember-demo__canvas > *').first().waitFor({ timeout: 10_000 });
      demos++;
    } catch {
      const error = await demo.locator('.ember-demo__error').textContent().catch(() => null);
      problems.push(`${path}: demo ${i + 1} rendered nothing${error ? `: ${error}` : ''}`);
    }
  }

  const broken = await page.evaluate(() =>
    Array.from(document.images)
      .filter((img) => img.complete && img.naturalWidth === 0 && img.getAttribute('loading') !== 'lazy')
      .map((img) => img.currentSrc || img.src),
  );
  for (const src of broken) problems.push(`${path}: broken image ${src}`);
}
await browser.close();
server.close();

if (problems.length) {
  console.error(`docs smoke: ${problems.length} problem(s)\n${problems.join('\n')}`);
  process.exit(1);
}
console.log(`docs smoke: ${pages.length} pages, ${demos} demos rendered, no errors`);
