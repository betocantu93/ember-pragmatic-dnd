import { expect, test } from '@playwright/test';
import { collectErrors, visit } from '../documentation/helpers.ts';

test('flourish basic: the button runs the post move flash on the card', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'flourish/basic');
  const card = page.getByTestId('flash-card');
  expect(await card.evaluate((el) => el.getAnimations().length)).toBe(0);
  await page.getByRole('button', { name: 'Run animation' }).click();
  expect(await card.evaluate((el) => el.getAnimations().length)).toBe(1);
  expect(errors).toEqual([]);
});
