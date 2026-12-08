---
title: Core package
description: The building blocks of every drag and drop experience, adapters, drop targets, monitors and utilities, as Ember modifiers and owner-bound functions.
---

# Core package

The core package, `@atlaskit/pragmatic-drag-and-drop`, holds the essential pieces of any drag and
drop experience. It is a framework-agnostic TypeScript library; `ember-pragmatic-dnd` adds Ember
lifetimes, live args and tracked state on top of it, and passes its options through unchanged.

```bash
pnpm add ember-pragmatic-dnd @atlaskit/pragmatic-drag-and-drop
```

Both are needed: the core package is a peer dependency, so your app has exactly one copy of it (two
copies would mount two adapters on `document`).

Pragmatic drag and drop keeps bundles small by splitting optional pieces into their own entry
points, and this addon mirrors that:

| What | Import from |
|---|---|
| [Element adapter](./adapters/element) and [tracked state](./tracked-state) | `ember-pragmatic-dnd` |
| [External adapter](./adapters/external) | `ember-pragmatic-dnd/adapter/drop-target-for-external`, `ember-pragmatic-dnd/adapter/monitor-for-external` |
| [Text selection adapter](./adapters/text-selection) | `ember-pragmatic-dnd/adapter/drop-target-for-text-selection`, `ember-pragmatic-dnd/adapter/monitor-for-text-selection` |
| [Utilities](./utilities) (`combine`, `once`, `reorder`, `preventUnhandled`, drag preview helpers, ...) | `@atlaskit/pragmatic-drag-and-drop/...`, used directly |

You can also use the [optional packages](../optional-packages/) for hitboxes, drop indicators,
auto scrolling, accessible drag handles, announcements and flourishes.

## Adapters

An _adapter_ teaches Pragmatic drag and drop how to handle dragging one kind of entity:

- [element adapter](./adapters/element): dragging elements that you made draggable
- [text selection adapter](./adapters/text-selection): dragging text selections
- [external adapter](./adapters/external): drags that started outside the current `window`
  (files, text or links from other windows and applications)

Every adapter provides a way to register a [drop target](./drop-targets) and a way to create a
[monitor](./monitors). The element adapter also provides `draggable`.

```ts
import { draggable, dropTargetForElements, monitorForElements } from 'ember-pragmatic-dnd';
import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external';
import { monitorForExternal } from 'ember-pragmatic-dnd/adapter/monitor-for-external';
import { dropTargetForTextSelection } from 'ember-pragmatic-dnd/adapter/drop-target-for-text-selection';
import { monitorForTextSelection } from 'ember-pragmatic-dnd/adapter/monitor-for-text-selection';
```

The external and text selection adapters attach listeners to `document` as soon as they are
imported, which is why they are not part of the root entry point: an app that only drags elements
never loads them.

## Draggables and drop targets are modifiers

Upstream registers an element with a function call and returns a cleanup function. In Ember, put a
modifier on the element: it registers when the element is inserted and cleans up when it is removed.

```gts
import { draggable, dropTargetForElements } from 'ember-pragmatic-dnd';

<template>
  <div {{draggable}}>Drag me</div>
  <div {{dropTargetForElements}}>Drop on me</div>
</template>
```

The modifiers take upstream's options as named args, without `element`. Args are read when
Pragmatic needs them, so changing one never re-registers. See [Ember bindings](../ember).

## Monitors are owned

A [monitor](./monitors) listens to drag operations anywhere. Pass an owner (usually `this`) and the
monitor is removed when the owner is destroyed:

```ts
import { monitorForElements } from 'ember-pragmatic-dnd';

export default class Board extends Component {
  monitor = monitorForElements(this, {
    onDragStart: () => console.log('an element started dragging'),
  });
}
```

`this.monitor` is a tracked [`MonitorState`](./tracked-state#monitorstate-dragtype).

## Utilities

[Utilities](./utilities) are small optional helpers that ship with the core package, such as
`reorder` for arrays or `preventUnhandled` for drops outside any drop target. Import them from
`@atlaskit/pragmatic-drag-and-drop` directly; they need no Ember wrapper.

## What's next

- [Element adapter](./adapters/element): draggables, drop targets and monitors for elements
- [Events](./events): what fires, in which order
- [Accessibility guidelines](../accessibility-guidelines) and
  [web platform design constraints](../web-platform-design-constraints)

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package) (Apache-2.0).
