import { expect, test } from '@playwright/test';
import { collectErrors, startDrag, visit } from '../helpers.ts';

const square = (row: number, col: number) => `.chess-square >> nth=${row * 8 + col}`;

test('chess: valid moves are marked while dragging, and dropping moves the piece', async ({ page }) => {
  const errors = collectErrors(page);
  await visit(page, 'documentation/chess');
  await expect(page.locator('.chess-square')).toHaveCount(64);
  const king = page.getByAltText('King');
  await expect(page.locator(square(3, 3)).getByAltText('King')).toBeVisible();

  // Mid drag: the 8 squares around the king show a dot; the square under the user is green
  await startDrag(page, king, page.locator(square(4, 4)));
  await expect(page.locator('.chess-square[style*="circle.svg"]')).toHaveCount(8);
  await expect(page.locator(square(4, 4))).toHaveCSS('background-color', 'rgb(144, 238, 144)');
  await expect(king).toHaveCSS('opacity', '0');
  await page.mouse.up();

  await expect(page.locator(square(4, 4)).getByAltText('King')).toBeVisible();
  await expect(page.locator(square(3, 3)).getByAltText('King')).toHaveCount(0);
  await expect(page.locator('.chess-square[style*="circle.svg"]')).toHaveCount(0);

  // An invalid move (pawn two squares) does nothing, and the square is pink while dragged over
  const pawn = page.getByAltText('Pawn');
  await startDrag(page, pawn, page.locator(square(3, 6)));
  await expect(page.locator(square(3, 6))).toHaveCSS('background-color', 'rgb(255, 192, 203)');
  await page.mouse.up();
  await expect(page.locator(square(1, 6)).getByAltText('Pawn')).toBeVisible();

  // A valid pawn move with dragTo
  await page.getByAltText('Pawn').dragTo(page.locator(square(2, 6)));
  await expect(page.locator(square(2, 6)).getByAltText('Pawn')).toBeVisible();
  expect(errors).toEqual([]);
});
