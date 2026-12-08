import { expect, type Locator, type Page } from '@playwright/test';

/** Collects console errors and page errors (ignoring missing favicon 404s). */
export function collectErrors(page: Page): string[] {
  const errors: string[] = [];
  page.on('console', (m) => {
    if (m.type() === 'error' && !/Failed to load resource.*404/.test(m.text())) errors.push(m.text());
  });
  page.on('pageerror', (e) => errors.push(e.message));
  return errors;
}

/** Opens `/examples/<package>/<example>` and waits for the lazily loaded example to render. */
export async function visit(page: Page, path: string): Promise<void> {
  await page.goto(`/examples/${path}`);
  await page.waitForSelector('[data-example-ready]', { state: 'attached' });
}

/**
 * Starts a native drag on `from` with the mouse and moves over `to` (point given relative to its
 * box, center by default), leaving the drag in progress. Call `page.mouse.up()` to drop.
 */
export async function startDrag(
  page: Page,
  from: Locator,
  to: Locator,
  { x, y }: { x?: number; y?: number } = {},
): Promise<void> {
  const a = await from.boundingBox();
  expect(a).not.toBeNull();
  await page.mouse.move(a!.x + a!.width / 2, a!.y + a!.height / 2);
  await page.mouse.down();
  await page.mouse.move(a!.x + a!.width / 2 + 5, a!.y + a!.height / 2 + 5, { steps: 3 });
  // let the browser start the drag (dragstart) before moving on
  await page.waitForTimeout(50);
  const b = await to.boundingBox();
  expect(b).not.toBeNull();
  const tx = b!.x + (x ?? b!.width / 2);
  const ty = b!.y + (y ?? b!.height / 2);
  await page.mouse.move(tx, ty, { steps: 8 });
  // The browser only fires `dragover` when the pointer moves (a person's pointer never stops
  // exactly): a last tiny move lets `onDrag` run for the drop target just entered.
  await page.mouse.move(tx + 1, ty, { steps: 1 });
}
