import { expect, test, type Page } from '@playwright/test';
import { collectErrors, visit } from '../documentation/helpers.ts';

/**
 * The drop indicator showcases of the react-drop-indicator docs (static: no dragging). Each one
 * renders the Glimmer drop indicators from `ember-pragmatic-dnd/drop-indicator/*`.
 */
const lines = (page: Page) => page.locator('[data-drop-indicator="line"]');

async function open(page: Page, example: string) {
  const errors = collectErrors(page);
  await visit(page, `react-drop-indicator/${example}`);
  return errors;
}

/** Computed style of each line: [edge it is drawn on, terminal display, color]. */
const lineInfo = (page: Page) =>
  lines(page).evaluateAll((els) =>
    els.map((el) => {
      const s = getComputedStyle(el);
      const terminal = getComputedStyle(el.firstElementChild!);
      const edge = /(top|right|bottom|left): var\(--main-axis-offset\)/.exec(el.getAttribute('style')!)?.[1] ?? null;
      return { edge, terminal: terminal.display, color: s.backgroundColor, width: el.getBoundingClientRect().width };
    }),
  );

test('box-edge: one line per edge, with a terminal', async ({ page }) => {
  const errors = await open(page, 'box-edge');
  const info = await lineInfo(page);
  expect(info.map((l) => l.edge)).toEqual(['top', 'right', 'bottom', 'left']);
  expect(info.every((l) => l.terminal === 'block')).toBe(true);
  expect(errors).toEqual([]);
});

test('box-appearance: default and warning colors', async ({ page }) => {
  const errors = await open(page, 'box-appearance');
  const [def, warning] = await lineInfo(page);
  expect(def!.color).not.toEqual(warning!.color);
  expect(errors).toEqual([]);
});

test('box-type: terminal, terminal-no-bleed and no-terminal', async ({ page }) => {
  const errors = await open(page, 'box-type');
  const info = await lineInfo(page);
  expect(info.map((l) => l.terminal)).toEqual(['block', 'block', 'none']);
  // the line starts after the terminal: the full-width line is the widest
  expect(info[2]!.width).toBeGreaterThan(info[0]!.width);
  expect(info[0]!.width).toBeGreaterThan(info[1]!.width);
  expect(errors).toEqual([]);
});

test('box-gap: lines are drawn in the middle of the gap', async ({ page }) => {
  const errors = await open(page, 'box-gap');
  await expect(lines(page)).toHaveCount(4);
  await expect(page.getByText('Vertical list')).toBeVisible();
  // the line after item A sits halfway between item A and item B (gap: space.200 = 16px)
  const a = (await page.getByText('item A').first().locator('..').boundingBox())!;
  const b = (await page.getByText('item B').first().locator('..').boundingBox())!;
  const line = (await lines(page).first().boundingBox())!;
  const middle = (a.y + a.height + b.y) / 2;
  expect(Math.abs(line.y + line.height / 2 - middle)).toBeLessThanOrEqual(1);
  expect(errors).toEqual([]);
});

test('box-indent: the line indent animates across levels', async ({ page }) => {
  const errors = await open(page, 'box-indent');
  const outer = page.locator('.rdi-indent-outer');
  const first = await outer.getAttribute('data-level');
  await expect(outer).not.toHaveAttribute('data-level', first!, { timeout: 3000 });
  expect(errors).toEqual([]);
});

test('box-overlap: the bottom of A and the top of B are drawn in the same place', async ({ page }) => {
  const errors = await open(page, 'box-overlap');
  const [bottomOfA, topOfB] = await lines(page).evaluateAll((els) => els.map((el) => el.getBoundingClientRect().top));
  expect(Math.abs(bottomOfA! - topOfB!)).toBeLessThanOrEqual(1);
  expect(errors).toEqual([]);
});

test('border-showcase: default and warning borders', async ({ page }) => {
  const errors = await open(page, 'border-showcase');
  await expect(page.getByText('default')).toBeVisible();
  await expect(page.getByText('warning')).toBeVisible();
  expect(errors).toEqual([]);
});

test('group-list: an active group', async ({ page }) => {
  const errors = await open(page, 'group-list');
  const group = page.locator('[style*="outline-style: solid"]');
  await expect(group).toHaveCount(1);
  await expect(group.getByText('item A')).toBeVisible();
  expect(errors).toEqual([]);
});

for (const axis of ['vertical', 'horizontal'] as const) {
  test(`list-item-${axis}: reorder-before, combine and reorder-after`, async ({ page }) => {
    const errors = await open(page, `list-item-${axis}`);
    const info = await lineInfo(page);
    expect(info.map((l) => l.edge)).toEqual(axis === 'vertical' ? ['top', 'bottom'] : ['left', 'right']);
    await expect(page.getByText('combine')).toBeVisible();
    expect(errors).toEqual([]);
  });
}

test('tree-item: every instruction, and blocked', async ({ page }) => {
  const errors = await open(page, 'tree-item');
  await expect(page.locator('.rdi-tree-item')).toHaveCount(10);
  // 4 lines + 1 border, twice
  await expect(lines(page)).toHaveCount(8);
  await expect(page.getByText('[Blocked] make-child')).toBeVisible();
  expect(errors).toEqual([]);
});

test('colors: standard and dedicated schemes', async ({ page }) => {
  const errors = await open(page, 'colors');
  await expect(page.getByText('standard', { exact: true })).toBeVisible();
  await expect(page.getByText('dedicated', { exact: true })).toBeVisible();
  await expect(lines(page)).toHaveCount(8);
  expect(errors).toEqual([]);
});
