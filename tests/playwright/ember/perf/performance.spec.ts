/**
 * 1,000-card board (examples/ember/app/examples/ember/performance.gts), through ember-pragmatic-dnd
 * and through raw upstream calls (`?mode=raw`). Records mount time, frame times and long tasks
 * while a real pointer drags a card across ~40 others, and how many DOM mutations that caused.
 *
 * Assertions are on behavior and render counts (deterministic). Timings are attached to the test
 * report and written to test-results/perf.json; they are compared, not thresholded, because CI
 * machines vary.
 */
import { expect, test, type Page } from '@playwright/test';
import { writeFileSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';

type Result = {
  mode: string;
  mountMs: number;
  frames: number;
  p50FrameMs: number;
  p95FrameMs: number;
  maxFrameMs: number;
  longTasks: number;
  longTaskMs: number;
  domMutationsDuringDrag: number;
  dropMs: number;
};

const results: Result[] = [];

async function measure(page: Page, mode: 'ember' | 'raw'): Promise<Result> {
  const start = Date.now();
  await page.goto(`/examples/ember/performance${mode === 'raw' ? '?mode=raw' : ''}`);
  await expect(page.locator('[draggable="true"]')).toHaveCount(1000);
  const mountMs = Date.now() - start;
  await expect(page.locator('.perf-board')).toHaveAttribute('data-mode', mode);

  // Frame and long task recorders, installed before the drag.
  await page.evaluate(() => {
    const w = window as unknown as Record<string, unknown>;
    const frames: number[] = [];
    const longTasks: number[] = [];
    let last = performance.now();
    let running = true;
    const tick = (now: number) => {
      frames.push(now - last);
      last = now;
      if (running) requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
    new PerformanceObserver((list) => list.getEntries().forEach((e) => longTasks.push(e.duration))).observe({
      type: 'longtask',
      buffered: false,
    });
    const mutations = { count: 0 };
    new MutationObserver((records) => (mutations.count += records.length)).observe(
      document.querySelector('.perf-board')!,
      { subtree: true, childList: true, attributes: true, characterData: true },
    );
    w.__perf = { frames, longTasks, mutations, stop: () => (running = false) };
  });

  const source = page.getByTestId('card-0-0');
  const box = (await source.boundingBox())!;

  await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2);
  await page.mouse.down();
  // Into column 2 and down over ~40 cards (the column scrolls itself via auto-scroll near the edge).
  const column = (await page.getByTestId('col-1').boundingBox())!;
  const x = column.x + column.width / 2;
  for (let i = 0; i <= 40; i++) {
    await page.mouse.move(x, column.y + 60 + i * 12, { steps: 2 });
  }
  // Come back to the column's middle (outside auto-scroll's edge hitbox, so the list stops moving)
  // and settle on the center of whichever card is there, not a gap between cards.
  const midY = column.y + column.height / 2;
  await page.mouse.move(x, midY, { steps: 4 });
  await page.waitForTimeout(250);
  const card = await page.evaluate(
    ([px, py]) => {
      for (let dy = 0; dy < 80; dy += 4) {
        const r = document.elementFromPoint(px, py + dy)?.closest('.perf-card')?.getBoundingClientRect();
        if (r) return { x: r.x + r.width / 2, y: r.y + r.height * 0.75 };
      }
      return null;
    },
    [x, midY] as const,
  );
  expect(card).not.toBeNull();
  await page.mouse.move(card!.x, card!.y, { steps: 2 });
  // Mid-drag: exactly one drop indicator, on the card under the pointer.
  await expect(page.locator('.perf-board [data-drop-indicator]')).toHaveCount(1);
  const mutationsDuringDrag = await page.evaluate(() => (window as any).__perf.mutations.count);

  const dropStart = Date.now();
  await page.mouse.up();
  await expect(page.getByTestId('col-0').locator('.perf-card')).toHaveCount(99);
  await expect(page.getByTestId('col-1').locator('.perf-card')).toHaveCount(101);
  const dropMs = Date.now() - dropStart;

  const { frames, longTasks } = await page.evaluate(() => {
    const p = (window as any).__perf;
    p.stop();
    return { frames: p.frames.slice(1) as number[], longTasks: p.longTasks as number[] };
  });
  const sorted = [...frames].sort((a, b) => a - b);
  const q = (p: number) => sorted[Math.min(sorted.length - 1, Math.floor(p * sorted.length))] ?? 0;
  return {
    mode,
    mountMs,
    frames: frames.length,
    p50FrameMs: +q(0.5).toFixed(1),
    p95FrameMs: +q(0.95).toFixed(1),
    maxFrameMs: +(sorted.at(-1) ?? 0).toFixed(1),
    longTasks: longTasks.length,
    longTaskMs: +longTasks.reduce((a, b) => a + b, 0).toFixed(1),
    domMutationsDuringDrag: mutationsDuringDrag,
    dropMs,
  };
}

test.describe('1,000 cards', () => {
  test.skip(({ browserName }) => browserName !== 'chromium', 'timings are recorded on Chromium only');

  for (const mode of ['raw', 'ember'] as const) {
    test(`drag across 40 cards (${mode})`, async ({ page }, info) => {
      const result = await measure(page, mode);
      results.push(result);
      info.annotations.push({ type: 'perf', description: JSON.stringify(result) });
      console.log(JSON.stringify(result));
      // Crossing ~40 cards adds/removes an indicator per card and toggles a few classes: the DOM
      // work is proportional to what changed, never to the 1,000 cards on the board.
      expect(result.domMutationsDuringDrag).toBeLessThan(300);
    });
  }

  test.afterAll(() => {
    if (!results.length) return;
    mkdirSync('test-results', { recursive: true });
    writeFileSync(join('test-results', 'perf.json'), JSON.stringify(results, null, 2));
  });
});
