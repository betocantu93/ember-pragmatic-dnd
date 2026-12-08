import { expect, test } from '@playwright/test';
import { collectErrors, startDrag, visit } from '../helpers.ts';

const square = (row: number, col: number) => `.chess-tutorial-square >> nth=${row * 8 + col}`;

test('chess tutorial, starter code: a board with a king and a pawn', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/chess-step-1');
  await expect(page.locator('.chess-tutorial-square')).toHaveCount(64);
  await expect(page.locator(square(3, 2)).getByAltText('King')).toBeVisible();
  await expect(page.locator(square(1, 6)).getByAltText('Pawn')).toBeVisible();
  await expect(page.getByAltText('King')).toHaveAttribute('draggable', 'false');
  expect(errors).toEqual([]);
});

test('chess tutorial, step 1: the king is draggable', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/chess-step-2');
  await expect(page.getByAltText('King')).toHaveAttribute('draggable', 'true');
  expect(errors).toEqual([]);
});

test('chess tutorial, step 1: the king fades while dragged', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/chess-step-3');
  const king = page.getByAltText('King');
  await startDrag(page, king, page.locator('body'), { x: 300, y: 300 });
  await expect(king).toHaveCSS('opacity', '0.4');
  await page.mouse.up();
  await expect(king).toHaveCSS('opacity', '1');
  expect(errors).toEqual([]);
});

test('chess tutorial, step 1: draggable pieces on the board', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/chess-step-4');
  const king = page.getByAltText('King');
  await startDrag(page, king, page.locator(square(4, 4)));
  await expect(king).toHaveCSS('opacity', '0.4');
  await page.mouse.up();
  await expect(king).toHaveCSS('opacity', '1');
  expect(errors).toEqual([]);
});

test('chess tutorial, step 2: squares are drop targets', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/chess-step-5');
  await startDrag(page, page.getByAltText('King'), page.locator(square(6, 6)));
  await expect(page.locator(square(6, 6))).toHaveCSS('background-color', 'rgb(135, 206, 235)');
  await page.mouse.up();
  await expect(page.locator(square(6, 6))).toHaveCSS('background-color', 'rgb(255, 255, 255)');
  expect(errors).toEqual([]);
});

for (const step of [6, 7]) {
  test(`chess tutorial, step 2 (${step}): valid moves are green, invalid ones pink`, async ({ page }) => {
    const errors = collectErrors(page);
    await visit(page, `documentation/chess-step-${step}`);
    const king = page.getByAltText('King');
    await startDrag(page, king, page.locator(square(4, 3)));
    await expect(page.locator(square(4, 3))).toHaveCSS('background-color', 'rgb(144, 238, 144)');
    const b = (await page.locator(square(6, 6)).boundingBox())!;
    await page.mouse.move(b.x + b.width / 2, b.y + b.height / 2, { steps: 8 });
    await expect(page.locator(square(6, 6))).toHaveCSS('background-color', 'rgb(255, 192, 203)');
    await expect(page.locator(square(4, 3))).toHaveCSS('background-color', 'rgb(211, 211, 211)');
    if (step === 7) {
      // canDrop: the king's own square is not a drop target for it
      const own = (await page.locator(square(3, 2)).boundingBox())!;
      await page.mouse.move(own.x + 5, own.y + 5, { steps: 8 });
      await expect(page.locator(square(3, 2))).toHaveCSS('background-color', 'rgb(211, 211, 211)');
    }
    await page.mouse.up();
    // the board does not move pieces yet
    await expect(page.locator(square(3, 2)).getByAltText('King')).toBeVisible();
    expect(errors).toEqual([]);
  });
}

test('chess tutorial, step 3: dropping moves the piece', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/chess-step-8');
  await page.getByAltText('King').dragTo(page.locator(square(4, 3)));
  await expect(page.locator(square(4, 3)).getByAltText('King')).toBeVisible();
  await expect(page.locator(square(3, 2)).getByAltText('King')).toHaveCount(0);
  // invalid: the king cannot jump two squares
  await page.getByAltText('King').dragTo(page.locator(square(6, 3)));
  await expect(page.locator(square(4, 3)).getByAltText('King')).toBeVisible();
  await page.getByAltText('Pawn').dragTo(page.locator(square(2, 6)));
  await expect(page.locator(square(2, 6)).getByAltText('Pawn')).toBeVisible();
  expect(errors).toEqual([]);
});
