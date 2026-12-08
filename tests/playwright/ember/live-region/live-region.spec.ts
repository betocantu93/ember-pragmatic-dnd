import { expect, test } from '@playwright/test';
import { collectErrors, visit } from '../documentation/helpers.ts';

const liveRegion = 'body > [role="status"]';

test('live-region basic: announces a message in a visually hidden live region', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'live-region/basic');
  await expect(page.getByText('This page has a live region announcement')).toBeVisible();
  await expect(page.locator(liveRegion)).toHaveText('Test message');
  expect(errors).toEqual([]);
});

test('live-region list with inline buttons: moves are announced', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'live-region/list-with-inline-buttons');
  const labels = () => page.locator('.lr-list-item__label').allTextContents();
  expect(await labels()).toEqual(['Item A', 'Item B', 'Item C']);
  await page.getByRole('button', { name: 'Move Item A down' }).click();
  expect(await labels()).toEqual(['Item B', 'Item A', 'Item C']);
  await expect(page.locator(liveRegion)).toHaveText('Item A moved to position 2 of 3');
  await page.getByRole('button', { name: 'Move Item C up' }).click();
  expect(await labels()).toEqual(['Item B', 'Item C', 'Item A']);
  await expect(page.locator(liveRegion)).toHaveText('Item C moved to position 2 of 3');
  // the first item cannot move up (its button is aria-disabled, which Playwright will not click)
  await expect(page.getByRole('button', { name: 'Move Item B up' })).toBeDisabled();
  await page.getByRole('button', { name: 'Move Item B up' }).dispatchEvent('click');
  expect(await labels()).toEqual(['Item B', 'Item C', 'Item A']);
  expect(errors).toEqual([]);
});
