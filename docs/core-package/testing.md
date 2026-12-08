---
title: Testing
description: How to test drag and drop experiences built with ember-pragmatic-dnd, in Ember rendering tests with native drag events, and in Playwright, Cypress or Puppeteer.
---

# Testing

Pragmatic drag and drop has thorough unit and browser tests, and so does this addon (upstream's own
unit tests are ported to QUnit and run through the Ember modifiers, and upstream's Playwright specs
run, unedited, against the ported examples). You don't need to test that the library works, but you
will want some tests that your experience does.

## Ember rendering tests

Ember tests run in a real browser, so `DragEvent` and `DataTransfer` exist: you don't need the
`jsdom` polyfills upstream's
[`unit-testing` package](https://atlassian.design/components/pragmatic-drag-and-drop/optional-packages/unit-testing/about)
provides. Fire native drag events on your elements, and Pragmatic dispatches its own events:

| Native event | What it is | Dispatched on |
|---|---|---|
| `"dragstart"` | a drag is starting | the draggable element |
| `"dragenter"` | the drag enters an element | the element being entered |
| `"dragover"` | the drag is over a valid drop target (_throttled_) | the drop target element |
| `"dragleave"` | the drag leaves an element | the element being left |
| `"drag"` | a drag is happening (_throttled_) | the draggable element |
| `"drop"` | the user dropped on a drop target | a drop target element |
| `"dragend"` | the drag finished | the draggable element |

Timing to keep in mind:

- `onGenerateDragPreview` fires _during_ `"dragstart"`.
- `onDragStart` fires in the animation frame after `"dragstart"`. Any later event (such as a drop)
  flushes a pending `onDragStart` first.
- `onDrag` comes from `"dragover"` (not `"drag"`, because of a Firefox bug), throttled to once per
  animation frame. `"dragleave"` and `"drag"` are mostly ignored.
- Tracked state ([`DraggableState`](./tracked-state) and friends) changes synchronously in those
  events; wait for `settled()` before asserting on the DOM.

How Pragmatic maps native events to its own may change, so keep these tests few and focused on your
outcomes (the list was reordered), and rely on a little browser testing for the rest.

```gts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import Board from 'my-app/components/board';

function fire(type: string, target: EventTarget, init: DragEventInit = {}) {
  target.dispatchEvent(
    new DragEvent(type, {
      bubbles: true,
      cancelable: true,
      dataTransfer: new DataTransfer(),
      ...init,
    }),
  );
}

const nextFrame = () => new Promise((resolve) => requestAnimationFrame(resolve));

module('Integration | Component | board', function (hooks) {
  setupRenderingTest(hooks);

  hooks.afterEach(function () {
    // finish any drag a failing test left behind
    fire('dragend', window);
    // undo the post-drop "honey pot" fix (it waits for the next pointer move)
    window.dispatchEvent(new PointerEvent('pointermove'));
  });

  test('a card can be moved to another column', async function (assert) {
    await render(<template><Board /></template>);
    const card = document.querySelector('[data-test-card="A0"]')!;
    const target = document.querySelector('[data-test-card="B0"]')!;

    // lift: onGenerateDragPreview now, onDragStart in the next frame
    fire('dragstart', card);
    await nextFrame();

    // [] -> [B0, column B]
    fire('dragenter', target);
    fire('drop', target);
    await settled();

    assert.dom('[data-test-column="B"] [data-test-card]').exists({ count: 17 });
  });
});
```

Pass `clientX` / `clientY` in `DragEventInit` when your drop targets use a
[hitbox](../optional-packages/hitbox) (closest edge, list item instruction): it reads the input
position against the element's bounding box.

## Playwright

Playwright's [`locator.dragTo()`](https://playwright.dev/docs/input#drag-and-drop) performs native
drag and drop:

```ts
import { test, expect } from '@playwright/test';

test('moves a card between columns', async ({ page }) => {
  await page.goto('/board');
  await expect(page.getByTestId('item-A0')).toBeVisible();
  await expect(page.getByTestId('column-A--card-list').locator('[draggable="true"]')).toHaveCount(16);

  await page.getByTestId('item-A0').dragTo(page.getByTestId('item-B0'));

  await expect(page.getByTestId('column-A--card-list').locator('[draggable="true"]')).toHaveCount(15);
  await expect(page.getByTestId('column-B--card-list').locator('[draggable="true"]')).toHaveCount(17);
});
```

This repository's `tests/playwright/` runs upstream's Playwright specs against the Ember examples
on Chromium, Firefox and WebKit, a good source of working patterns.

## Cypress

With [Cypress](https://www.cypress.io/), trigger drag events with
[`force: true`](https://docs.cypress.io/guides/core-concepts/interacting-with-elements#Forcing) so
they fire on the right elements. `.trigger('dragstart')` fires a plain `Event` by default: set
`eventConstructor: 'DragEvent'` and pass a `DataTransfer` (it can be empty, or carry data with
`setData()`).

```ts
it('moves a card between columns', () => {
  const options = { force: true, eventConstructor: 'DragEvent', dataTransfer: new DataTransfer() };

  cy.visit('/board');
  cy.get('[data-testid="item-A0"]').should('be.visible');
  cy.get('[data-testid="column-B--card-list"]').find('[draggable="true"]').should('have.length', 16);

  cy.get('[data-testid="item-A0"]').trigger('dragstart', options);
  cy.get('[data-testid="item-B0"]').trigger('dragenter', options).trigger('drop', options);

  cy.get('[data-testid="column-B--card-list"]').find('[draggable="true"]').should('have.length', 17);
});
```

## Puppeteer

With [Puppeteer](https://pptr.dev/), call `page.setDragInterception(true)` before dragging. It also
lets you drag files in:

```ts
await page.setDragInterception(true);
const data = { dragOperationsMask: 1, files: ['./package.json'], items: [] };

const body = await page.$('body');
const dropTarget = await page.$('[data-testid="drop-target"]');
await body.dragEnter(data);
await dropTarget.dragEnter(data);
await dropTarget.drop(data);

await page.waitForSelector('[data-testid="dropped-files"]', { visible: true });
```

## WebdriverIO

Upstream could not get drag and drop tests working with
[WebdriverIO](https://webdriver.io/docs/api/element/dragAndDrop/) and has parked the question.

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package/testing/about) (Apache-2.0).
