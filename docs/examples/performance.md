---
title: 1,000 cards
description: A 1,000-card board measured through ember-pragmatic-dnd and through raw upstream calls.
---

# 1,000 cards

Ten columns of a hundred cards: every card is draggable and a drop target with closest-edge
detection, every column is a drop target with auto-scroll. Not an upstream example: it checks what
upstream sells itself on, that a drag does no work per pointer move unless something changed.

<EmberDemo name="ember/performance" />

## Measured

`tests/playwright/ember/perf/performance.spec.ts` mounts the board twice, through ember-pragmatic-dnd
and through upstream's functions called by hand from a modifier (`?mode=raw`), then drags a card with
real pointer events across about 40 cards (auto-scrolling the column) and drops it. Chromium, five
runs each, on a cloud container:

| | Raw upstream calls | ember-pragmatic-dnd |
|---|---|---|
| Mount (1,000 draggables + 1,010 drop targets) | ~430 ms | ~470 ms |
| Frame time during the drag, p50 / p95 | 16.7 / 16.7 ms | 16.7 / 16.7 ms |
| Long tasks during the drag | 0 | 0 |
| DOM mutations during the drag | ~130 | ~130 |
| Drop to re-render | ~30 ms | ~25 ms |

The drag itself costs the same: the modifiers never re-run, and the tracked state only changes when
a card's closest edge changes. Mounting is about 10% slower, from creating a component, a modifier and
two state objects per card.

- Ember source: [`examples/ember/app/examples/ember/performance.gts`](https://github.com/betocantu93/ember-pragmatic-dnd/blob/main/examples/ember/app/examples/ember/performance.gts)
