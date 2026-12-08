import { expect, test, type Page } from '@playwright/test';
import { collectErrors, startDrag, visit } from './helpers.ts';

const order = (page: Page) =>
  page.locator('.pf-field').evaluateAll((els) => els.map((el) => el.getAttribute('data-testid')!.replace('pf-field-', '')));

test('pinned fields: drag a field to reorder it', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/pinned-fields');
  expect(await order(page)).toEqual(['priority', 'assignee', 'reporter', 'labels', 'story-points', 'due-date']);
  const field = (id: string) => page.getByTestId(`pf-field-${id}`);

  // no indicator where a drop would not move the field (the bottom of the previous field)
  const assignee = (await field('assignee').boundingBox())!;
  await startDrag(page, field('reporter'), field('assignee'), { x: 50, y: assignee.height - 4 });
  await expect(field('reporter')).toHaveCSS('opacity', '0.4');
  await expect(page.locator('[data-drop-indicator="line"]')).toHaveCount(0);
  // an indicator at the top of the first field
  const priority = (await field('priority').boundingBox())!;
  await page.mouse.move(priority.x + 50, priority.y + 4, { steps: 5 });
  await page.mouse.move(priority.x + 51, priority.y + 4);
  await expect(field('priority').locator('[data-drop-indicator="line"]')).toHaveCount(1);
  await page.mouse.up();
  expect(await order(page)).toEqual(['reporter', 'priority', 'assignee', 'labels', 'story-points', 'due-date']);
  await expect(field('reporter')).toHaveCSS('opacity', '1');

  // dragTo: due date to the top half of labels
  await field('due-date').dragTo(field('labels'), { targetPosition: { x: 50, y: 5 } });
  expect(await order(page)).toEqual(['reporter', 'priority', 'assignee', 'due-date', 'labels', 'story-points']);
  expect(errors).toEqual([]);
});
