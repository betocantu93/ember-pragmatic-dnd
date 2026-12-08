---
title: Utilities
description: Optional helpers from the core package (combine, once, reorder, preventUnhandled) and the shared TypeScript types, used directly from Ember.
---

# Utilities

All the utilities on this page are optional, and you can swap them for your own. They come from the
core package and need no Ember wrapper: import them from `@atlaskit/pragmatic-drag-and-drop`.

::: info Import paths
The core package publishes each utility at `@atlaskit/pragmatic-drag-and-drop/utils/<name>`
(`utils/combine`, `utils/once`, `utils/reorder`, `utils/prevent-unhandled`, ...). The older paths
used in upstream's docs (`/combine`, `/reorder`, `/element/...`, `/external/...`) still work but are
deprecated.
:::

## `combine`

Upstream's draggables, drop targets and monitors return cleanup functions, and `combine` merges
several into one. With `ember-pragmatic-dnd` you rarely need it: modifiers and owner-bound monitors
clean up after themselves.

It is still handy when you write your own [function-based modifier](https://github.com/ember-modifier/ember-modifier)
around upstream functions, or a modifier that adds several registrations, since a function modifier
can return its cleanup:

```gts
import { modifier } from 'ember-modifier';
import { combine } from '@atlaskit/pragmatic-drag-and-drop/utils/combine';
import { autoScrollForElements } from '@atlaskit/pragmatic-drag-and-drop-auto-scroll/element';
import { blockDraggingToIFrames } from '@atlaskit/pragmatic-drag-and-drop/utils/block-dragging-to-iframes';

// (the same as `{{autoScrollForElements}}` plus `blockDraggingToIFrames`, in one modifier)
const scrollAndBlock = modifier((element: HTMLElement) =>
  combine(autoScrollForElements({ element }), blockDraggingToIFrames({ element })),
);

<template>
  <div {{scrollAndBlock}}></div>
</template>
```

## `once`

Wraps a function so it only runs once, and returns the first result afterwards. Useful when a drop
target's `getData` is expensive, as `getData` is called repeatedly during a drag.

```ts
import { once } from '@atlaskit/pragmatic-drag-and-drop/utils/once';
import { attachClosestEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge';

// in a component: compute the expensive part once, and still attach fresh hitbox data
getExpensiveDataOnce = once(() => computeExpensiveData(this.args.item));

getData = ({ input, element }: ElementDropTargetGetFeedbackArgs) =>
  attachClosestEdge(this.getExpensiveDataOnce(), { input, element, allowedEdges: ['top'] });
```

You can also compute the data outside `getData` (`getData = () => this.data` with a cached getter).

## `reorder`

Returns a new array with one item moved. It does not modify the original array or its items.

```ts
import { reorder } from '@atlaskit/pragmatic-drag-and-drop/utils/reorder';

const reordered = reorder({ list: ['A', 'B', 'C'], startIndex: 0, finishIndex: 1 });
console.log(reordered); // ['B', 'A', 'C']
```

Assign the result to a `@tracked` array and the template re-renders. To take the closest edge of the
drop target into account, see `reorderWithEdge` and `getReorderDestinationIndex` in the
[hitbox package](../optional-packages/hitbox#utilities).

## `preventUnhandled`

Sometimes you want to allow a drop even when no drop target accepts it:

- you disabled the native drag preview and don't want the browser's "cancel" animation (a delay the
  user can't see) when a drag is cancelled
- you want to block the browser's default when an external entity is dropped (such as a file
  opening in a new tab)

Call `preventUnhandled.start()` from a monitor:

```ts
import { monitorForExternal } from 'ember-pragmatic-dnd/adapter/monitor-for-external';
import { preventUnhandled } from '@atlaskit/pragmatic-drag-and-drop/utils/prevent-unhandled';

// in a component or service
monitor = monitorForExternal(this, {
  // when any external drag starts, block unhandled drops
  onDragStart: () => preventUnhandled.start(),
});
```

`preventUnhandled.start()` only applies to the current drag operation: call it again for each drag.
Use `preventUnhandled.stop()` to stop blocking during a drag.

The [file example](./adapters/external#files) uses it so that dropping a file next to the drop target
does nothing.

## Types

The core package has an entry point for shared TypeScript types. You rarely need them explicitly:
inference usually does the job. [Adapters](./index#adapters) also export their own types.

```ts
import type {
  // information about a drop target: { element, data, dropEffect }
  DropTargetRecord,
  // coordinates: { x: number, y: number }
  Position,
  // the user's current input
  Input,
  // the state of a drag at one point: input and DropTargetRecord[]
  DragLocation,
  // the initial, current and previous DragLocations
  DragLocationHistory,
  // the type of upstream's cleanup functions
  CleanupFn,
  // the drag types, for generic code (e.g. DropTargetState<TData, ExternalDragType>)
  ElementDragType,
  ExternalDragType,
  TextSelectionDragType,
  // mostly useful to other packages
  AllDragTypes,
  MonitorArgs,
  BaseEventPayload,
} from '@atlaskit/pragmatic-drag-and-drop/types';
```

`ember-pragmatic-dnd` adds its own [tracked state](./tracked-state) types (`DraggableState`,
`DropTargetState`, `MonitorState`, `DraggableStatus`) and the modifiers' signature types.

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package/utilities) (Apache-2.0).
