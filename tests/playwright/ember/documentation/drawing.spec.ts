import { expect, test, type Page } from '@playwright/test';
import { collectErrors, visit } from './helpers.ts';

/** Number of painted pixels on the canvas. */
const painted = (page: Page) =>
  page.getByTestId('drawing-canvas').evaluate((canvas: HTMLCanvasElement) => {
    const { data } = canvas.getContext('2d')!.getImageData(0, 0, canvas.width, canvas.height);
    let count = 0;
    for (let i = 3; i < data.length; i += 4) if (data[i]! > 0) count++;
    return count;
  });

test('drawing: dragging on the canvas draws a line, in the selected color; reset clears it', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/drawing');
  const canvas = page.getByTestId('drawing-canvas');
  // the resize observer syncs the drawable area with the canvas' visual size
  const box = (await canvas.boundingBox())!;
  await expect.poll(() => canvas.evaluate((c: HTMLCanvasElement) => [c.width, c.height])).toEqual([
    Math.round(box.width),
    Math.round(box.height),
  ]);
  expect(await painted(page)).toBe(0);

  await page.getByRole('button', { name: 'blue' }).click();
  await expect(page.getByRole('button', { name: 'blue' })).toHaveAttribute('aria-pressed', 'true');
  await expect(page.getByRole('button', { name: 'red' })).toHaveAttribute('aria-pressed', 'false');

  // a real drag across the canvas
  await page.mouse.move(box.x + 50, box.y + 50);
  await page.mouse.down();
  for (let i = 1; i <= 20; i++) await page.mouse.move(box.x + 50 + i * 15, box.y + 50 + i * 5);
  await page.mouse.up();
  // WebKit fires fewer `drag` events per mouse move than Chromium, so fewer segments get painted
  // (~530 px vs >1000): any visible stroke is a pass.
  await expect.poll(() => painted(page)).toBeGreaterThan(300);

  // the stroke is blue-ish (color.background.accent.blue.subtle): average every painted pixel
  // (a fixed sample point can fall between WebKit's sparser segments)
  const [r, g, b] = await canvas.evaluate((c: HTMLCanvasElement) => {
    const { data } = c.getContext('2d')!.getImageData(0, 0, c.width, c.height);
    const sum = [0, 0, 0];
    let n = 0;
    for (let i = 0; i < data.length; i += 4) {
      if (data[i + 3]! === 0) continue;
      sum[0] += data[i]!;
      sum[1] += data[i + 1]!;
      sum[2] += data[i + 2]!;
      n++;
    }
    return sum.map((v) => v / Math.max(n, 1));
  });
  expect(b).toBeGreaterThan(r!);
  expect(b).toBeGreaterThan(g! - 10);

  await page.getByRole('button', { name: 'Reset' }).click();
  expect(await painted(page)).toBe(0);
  expect(errors).toEqual([]);
});
