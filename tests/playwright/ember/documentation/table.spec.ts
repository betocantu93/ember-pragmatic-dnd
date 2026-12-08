import { expect, test, type Page } from '@playwright/test';
import { collectErrors, startDrag, visit } from './helpers.ts';

const rowIds = (page: Page) =>
  page.locator('tbody tr').evaluateAll((rows) => rows.map((row) => row.getAttribute('data-testid')!.replace('table-row-', '')));
const headers = (page: Page) =>
  page.locator('thead th').evaluateAll((ths) => ths.map((th) => th.getAttribute('data-testid')!.replace('table-header-', '')));
const handle = (page: Page, testId: string) => page.getByTestId(testId).getByRole('button', { name: 'Reorder' });

test('table: reorder rows by dragging the handle', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/table');
  await expect(page.locator('tbody tr')).toHaveCount(20);
  expect((await rowIds(page)).slice(0, 4)).toEqual(['id:0', 'id:1', 'id:2', 'id:3']);

  // mid drag: a line on the closest edge of the row under the user
  const target = page.getByTestId('table-row-id:2');
  const box = (await target.boundingBox())!;
  await startDrag(page, handle(page, 'table-row-id:0'), target, { x: 200, y: box.height - 4 });
  await expect(target.locator('[data-drop-indicator="line"]')).toHaveCount(3); // one per cell
  await expect(target.locator('[data-drop-indicator="line"]').first()).toHaveAttribute('style', /bottom:/);
  await page.mouse.up();
  expect((await rowIds(page)).slice(0, 4)).toEqual(['id:1', 'id:2', 'id:0', 'id:3']);
  // menu alternative: move the (new) first row down
  await handle(page, 'table-row-id:1').click();
  await page.getByRole('menuitem', { name: 'Move down' }).click();
  expect((await rowIds(page)).slice(0, 4)).toEqual(['id:2', 'id:1', 'id:0', 'id:3']);
  expect(errors).toEqual([]);
});

test('table: reorder columns by dragging a header onto a column', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/table');
  expect(await headers(page)).toEqual(['status', 'description', 'assignee']);
  const assignee = page.getByTestId('table-header-assignee');
  const box = (await assignee.boundingBox())!;
  await startDrag(page, handle(page, 'table-header-status'), assignee, { x: box.width - 30, y: box.height / 2 });
  // the dragged header is dimmed; the other columns are full height drop targets
  await expect(page.getByTestId('table-header-status')).toHaveClass(/table-th--dragging/);
  await expect(page.locator('.table-column-drop-target')).toHaveCount(2);
  await page.mouse.up();
  expect(await headers(page)).toEqual(['description', 'assignee', 'status']);
  await expect(page.locator('.table-column-drop-target')).toHaveCount(0);
  // cells follow the columns
  await expect(page.locator('tbody tr').first().locator('td').nth(2)).toContainText(/todo|done|in progress/i);

  // menu alternative
  await handle(page, 'table-header-status').click();
  await page.getByRole('menuitem', { name: 'Move left' }).click();
  expect(await headers(page)).toEqual(['description', 'status', 'assignee']);
  expect(errors).toEqual([]);
});

test('table: resize a column with the handle between two headers', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/table');
  const width = async (property: string) => Math.round((await page.getByTestId(`table-header-${property}`).boundingBox())!.width);
  const status = await width('status');
  const description = await width('description');
  const resizer = page.getByTestId('table-resizer-status');
  const box = (await resizer.boundingBox())!;
  const x = box.x + box.width / 2;
  const y = box.y + 20;
  await page.mouse.move(x, y);
  await page.mouse.down();
  await page.mouse.move(x + 5, y, { steps: 2 });
  await page.waitForTimeout(50); // let the browser start the drag
  await page.mouse.move(x + 60, y, { steps: 8 });
  // the width follows `onDrag` (throttled `drag` events): let one fire at the final position
  await page.waitForTimeout(100);
  await page.mouse.up();
  // (the drag starts a few pixels after the pointer goes down: the resize is relative to that point)
  const grown = (await width('status')) - status;
  expect(grown).toBeGreaterThan(20);
  expect(grown).toBeLessThanOrEqual(60);
  expect(await width('description')).toBe(description - grown);
  expect(errors).toEqual([]);
});
