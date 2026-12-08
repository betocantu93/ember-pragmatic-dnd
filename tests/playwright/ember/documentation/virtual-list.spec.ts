import { expect, test, type Page } from '@playwright/test';
import { collectErrors, startDrag, visit } from './helpers.ts';

const item = (page: Page, label: string) => page.locator(`.vl-item-inner[data-item-id="${label}"]`);
const handle = (page: Page, label: string) => page.getByRole('button', { name: `Reorder Task: ${label}`, exact: true });
/** Rendered item ids, in visual (top to bottom) order. */
const visibleOrder = (page: Page) =>
  page.locator('.vl-item-inner').evaluateAll((els) =>
    els
      .map((el) => ({ id: el.getAttribute('data-item-id')!, top: el.getBoundingClientRect().top }))
      .sort((a, b) => a.top - b.top)
      .map((e) => e.id),
  );

test('virtual list: only the visible items are rendered, and scrolling renders more', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/virtual-list');
  await expect(item(page, 'task:0')).toBeVisible();
  const rendered = await page.locator('.vl-item-inner').count();
  expect(rendered).toBeGreaterThan(5);
  expect(rendered).toBeLessThan(20);
  // total height is that of all 200 items
  await expect(page.locator('.vl-inner')).toHaveAttribute('style', /height: 9200px/);
  await page.getByTestId('vl-scroll-container').evaluate((el) => (el.scrollTop = 46 * 100));
  await expect(item(page, 'task:100')).toBeVisible();
  await expect(item(page, 'task:0')).toHaveCount(0);
  expect(errors).toEqual([]);
});

test('virtual list: reorder by dragging the handle; auto-scroll', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/virtual-list');
  expect((await visibleOrder(page)).slice(0, 4)).toEqual(['task:0', 'task:1', 'task:2', 'task:3']);

  const target = item(page, 'task:2');
  const box = (await target.boundingBox())!;
  await startDrag(page, handle(page, 'task:0'), target, { x: 100, y: box.height - 5 });
  await expect(item(page, 'task:0')).toHaveCSS('opacity', '0.4');
  await expect(page.locator('[data-drop-indicator="line"]')).toHaveCount(1);
  await page.mouse.up();
  expect((await visibleOrder(page)).slice(0, 4)).toEqual(['task:1', 'task:2', 'task:0', 'task:3']);
  await expect(item(page, 'task:0')).toHaveCSS('opacity', '1');

  // auto-scroll: hold an item over the bottom edge of the scroll container
  const container = page.getByTestId('vl-scroll-container');
  const c = (await container.boundingBox())!;
  await startDrag(page, handle(page, 'task:1'), container, { x: 100, y: c.height - 10 });
  await expect.poll(() => container.evaluate((el) => el.scrollTop), { timeout: 5000 }).toBeGreaterThan(200);
  await page.mouse.up();
  expect(errors).toEqual([]);
});

// Its own page: after a drag released over the container's edge, WebKit's drag emulation in
// Playwright can leave the pointer in a state where the next click never lands.
test('virtual list: menu alternative, "Move to bottom"', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/virtual-list');
  // "Move to bottom" moves the item to the end and scrolls to it
  await handle(page, 'task:2').click();
  await page.getByRole('menuitem', { name: 'Move to bottom' }).click();
  await expect(item(page, 'task:2')).toBeInViewport();
  expect((await visibleOrder(page)).at(-1)).toBe('task:2');
  expect(errors).toEqual([]);
});
