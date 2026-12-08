---
title: Web platform design constraints
description: The design constraints that come with the browser's native drag and drop - cursors controlled by the drop effect, and the browser's styling of native drag previews.
---

# Web platform design constraints

Pragmatic drag and drop is built on the web platform's native drag and drop. That brings big wins in
speed and flexibility, and a few design constraints.

::: info
These constraints apply to every native drag and drop on the web, so users are already familiar with
them.
:::

## Cursors

The [drag and drop specification](https://html.spec.whatwg.org/multipage/dnd.html#dom-datatransfer-dropeffect)
leaves very little control over the cursor. (Ideally it would be `cursor: grabbing` while dragging.)

During a drag, the cursor is controlled **only** by the drag operation's
[`dropEffect`](https://html.spec.whatwg.org/multipage/dnd.html#dom-datatransfer-dropeffect). Set it
with a drop target's [`getDropEffect`](./core-package/drop-targets#getdropeffect) arg.

| `dropEffect` | Cursor | Notes |
|---|---|---|
| `"move"` | `default` | |
| `"link"` | `alias` | Safari uses `default` |
| `"copy"` | `copy` | |
| `"none"` | `default` | |

### Known browser bugs

- Chrome: the cursor sometimes inconsistently uses the `cursor` of the element being dragged over.
- Chrome: the cursor can flash `copy` as a drag starts
  ([bug](https://bugs.chromium.org/p/chromium/issues/detail?id=1356797)).

## Native drag previews

Browsers apply some styles to [native drag previews](./core-package/adapters/drag-previews) that
cannot be controlled, and that vary slightly between browsers:

- a slightly lower opacity (about `opacity: 0.8`)
- a small drop shadow

::: warning Low opacity on large previews on Windows
In every browser on Windows, a native drag preview wider or taller than `280px` gets a much lower
opacity. To avoid dimmed previews on Windows, keep native previews under 280px x 280px, or only
there:

```ts
const preview = document.createElement('div');

if (navigator.platform.includes('Win32')) {
  preview.style.maxWidth = '280px';
  preview.style.maxHeight = '280px';
}
```

Tested on Windows 11 with Edge 116, Chrome 116 and Firefox 117.
:::

With an Ember-rendered preview (`in-element`), apply the same limit with a CSS class on Windows.

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/web-platform-design-constraints) (Apache-2.0).
