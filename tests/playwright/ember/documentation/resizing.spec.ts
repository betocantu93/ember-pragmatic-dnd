import { expect, test } from '@playwright/test';
import { collectErrors, visit } from './helpers.ts';

test('resizing: dragging the divider resizes the sidebar, within its min and max width', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/resizing');
  const sidebar = page.getByTestId('resizing-sidebar');
  const divider = page.getByTestId('resizing-divider');
  const width = async () => Math.round((await sidebar.boundingBox())!.width);
  expect(await width()).toBe(260);
  await expect(page.getByRole('button', { name: /Navigation System/ })).toBeVisible();

  const drag = async (dx: number, check?: () => Promise<void>) => {
    const box = (await divider.boundingBox())!;
    const x = box.x + box.width / 2;
    const y = box.y + 100;
    await page.mouse.move(x, y);
    await page.mouse.down();
    await page.mouse.move(x + Math.sign(dx) * 5, y, { steps: 2 });
    await page.waitForTimeout(50); // let the browser start the drag
    await page.mouse.move(x + dx, y, { steps: 10 });
    await check?.();
    await page.mouse.up();
  };

  // while dragging, the sidebar follows the pointer and the divider ignores the pointer
  await drag(100, async () => {
    // (`onDrag` runs on the throttled `drag` events: it may lag the pointer by a move or two)
    await expect.poll(width).toBeGreaterThan(300);
    await expect(divider).toHaveCSS('pointer-events', 'none');
  });
  expect(await width()).toBe(360);
  await expect(divider).toHaveCSS('pointer-events', 'auto');

  await drag(400);
  expect(await width()).toBe(450); // max
  await drag(-500);
  expect(await width()).toBe(150); // min
  expect(errors).toEqual([]);
});
