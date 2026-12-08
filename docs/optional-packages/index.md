---
title: Optional packages
description: The optional Pragmatic drag and drop packages, which ones Ember uses directly, and the Ember ports of the React-only drop indicator and drag handle packages.
---

# Optional packages

Beyond the required [core package](../core-package/), Pragmatic drag and drop has optional
packages. Like the core package, they use entry points rather than exporting everything from the
package root, so every app gets the smallest bundle without relying on tree shaking.

| Package | In Ember | |
|---|---|---|
| [hitbox](./hitbox) | used directly | adds interaction information (closest edge, list item and tree item instructions) to a drop target's data. Plain JavaScript |
| [drop indicator](./drop-indicator) | **ported**: `ember-pragmatic-dnd/drop-indicator/*` | components that draw drop indicators (lines, borders). Upstream's is React only |
| [auto scroll](./auto-scroll) | modifiers: `ember-pragmatic-dnd/auto-scroll/*` | better automatic scrolling during a drag |
| [accessibility](./accessibility) | **ported**: `ember-pragmatic-dnd/accessibility/*` | `DragHandleButton`, a button styled as a drag handle. Upstream's is React only |
| [live region](./live-region) | used directly | announces messages to screen reader users |
| [flourish](./flourish) | used directly | small effects, such as a flash after a drop |

Install the ones you use; the addon declares hitbox and auto-scroll as optional peer dependencies.

```bash
pnpm add @atlaskit/pragmatic-drag-and-drop-hitbox        # closest edge, list item, tree item
pnpm add @atlaskit/pragmatic-drag-and-drop-auto-scroll   # auto scrolling
pnpm add @atlaskit/pragmatic-drag-and-drop-live-region   # screen reader announcements
pnpm add @atlaskit/pragmatic-drag-and-drop-flourish      # post-move flash
```

The drop indicators and drag handle buttons ship with `ember-pragmatic-dnd` itself: there is no
React or Emotion to install. The `list-item` and `tree-item` drop indicators draw hitbox
instructions, so they need the hitbox package.

## Not ported

- `react-beautiful-dnd-migration` and `react-beautiful-dnd-autoscroll`: migration layers for React
  apps moving off `react-beautiful-dnd`.
- `unit-testing`: `DragEvent` and `DOMRect` polyfills for `jsdom`. Ember tests run in a real
  browser, which has both (see [testing](../core-package/testing)).

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/optional-packages) (Apache-2.0).
