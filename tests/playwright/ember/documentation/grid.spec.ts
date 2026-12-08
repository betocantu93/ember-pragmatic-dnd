import { expect, test } from '@playwright/test';

test('grid: dropping an image on another swaps them', async ({ page }) => {
  const errors: string[] = [];
  page.on('console', (m) => m.type() === 'error' && !m.text().includes('404') && errors.push(m.text()));
  page.on('pageerror', (e) => errors.push(e.message));
  await page.goto('/examples/documentation/grid');
  const items = page.getByTestId('grid-item');
  await expect(items).toHaveCount(6);
  const srcs = async () => items.evaluateAll((els) => els.map((el) => (el as HTMLImageElement).src.split('/').pop()));
  expect(await srcs()).toEqual(['battery.png', 'drill.png', 'koala.png', 'ui.png', 'wallet.png', 'yeti.png']);
  // all images loaded
  await expect.poll(() => items.evaluateAll((els) => els.every((el) => (el as HTMLImageElement).naturalWidth > 0))).toBe(true);

  await items.nth(0).dragTo(items.nth(4));
  expect(await srcs()).toEqual(['wallet.png', 'drill.png', 'koala.png', 'ui.png', 'battery.png', 'yeti.png']);
  // states reset after the drop
  await expect(page.locator('.grid-item--over, .grid-item--dragging')).toHaveCount(0);
  expect(errors).toEqual([]);
});
