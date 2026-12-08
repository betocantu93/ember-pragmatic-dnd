---
title: Element adapter
description: Make elements draggable, mark drop targets for them and monitor element drags, with the draggable and dropTargetForElements modifiers and monitorForElements.
---

# Element adapter

The element adapter powers rich experiences such as lists, boards, grids, trees and resizing. It
has three essential pieces, all exported from the root entry point:

- [`draggable`](#draggable): a modifier that makes an element draggable
- [`dropTargetForElements`](#drop-target-for-elements): a modifier that marks an element as a
  [drop target](../drop-targets) for draggable elements
- [`monitorForElements`](#monitor-for-elements): a [monitor](../monitors) that listens to element
  drags anywhere

```ts
import { draggable, dropTargetForElements, monitorForElements } from 'ember-pragmatic-dnd';
```

Optional helpers for the element adapter live in the core package and are used directly:
[`setCustomNativeDragPreview`, `pointerOutsideOfPreview`, `centerUnderPointer`,
`preserveOffsetOnSource`, `disableNativeDragPreview` and `scrollJustEnoughIntoView`](./drag-previews),
plus [`blockDraggingToIFrames`](#blockdraggingtoiframes) and
[`formatURLsForExternal`](#data-for-external-consumers). Some [utilities](../utilities) will likely
be useful too.

## Draggable

A draggable is an `HTMLElement` the user can drag. It can sit outside any drop target or inside any
number of nested drop targets.

```gts
import { draggable } from 'ember-pragmatic-dnd';

<template>
  <div {{draggable}}>Drag me</div>
</template>
```

While a drag is in progress you can:

- add new draggables
- remount a draggable (a draggable added on the same element is treated as the original one)
- change the size of the dragging element (the drag preview does not change: it was captured in
  `onGenerateDragPreview`)
- remove the dragging element. Its events (such as `onDrag`) stop firing; a common need in
  [virtual lists](../recipes/virtualization)

An element can only be registered as one draggable; registering it twice logs a warning.

### Arguments

`{{draggable}}` takes upstream's `draggable()` options as named args, except `element` (the element
the modifier is on), plus `state`:

| Arg | Type | |
|---|---|---|
| `dragHandle` | `Element \| null` | the part of the element that starts a drag ([drag handles](#drag-handles)) |
| `canDrag` | `(args: ElementGetFeedbackArgs) => boolean` | allow or block a drag as it starts ([conditional dragging](#conditional-dragging)) |
| `getInitialData` | `(args: ElementGetFeedbackArgs) => Record<string, unknown>` | data attached once, as the drag starts ([typing data](../recipes/typing-data)) |
| `getInitialDataForExternal` | `(args: ElementGetFeedbackArgs) => { [mediaType: string]: string }` | native data for other windows and applications ([below](#data-for-external-consumers)) |
| `onGenerateDragPreview`, `onDragStart`, `onDrag`, `onDropTargetChange`, `onDrop` | event handlers | see [events](../events) |
| `state` | `DraggableState` | tracked lifecycle state ([tracked state](../tracked-state)) |

```ts
type ElementGetFeedbackArgs = {
  /** The user input as the drag is trying to start */
  input: Input;
  /** The draggable element */
  element: HTMLElement;
  /** The drag handle of the draggable, if any */
  dragHandle: Element | null;
};
```

Every arg is read when Pragmatic needs it, so passing a new function, or a handle element that only
exists after render, takes effect on the next drag without re-registering.

### Drag handles

By default the whole draggable acts as its drag handle. Pass `dragHandle` to make one child element
the only part that starts a drag:

```gts
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { modifier } from 'ember-modifier';
import { draggable } from 'ember-pragmatic-dnd';

export default class Card extends Component {
  @tracked handle: HTMLElement | null = null;

  setHandle = modifier((element: HTMLElement) => {
    this.handle = element;
  });

  <template>
    <div {{draggable dragHandle=this.handle}}>
      <button type="button" {{this.setHandle}}>⠿</button>
      {{@title}}
    </div>
  </template>
}
```

`dragHandle` is read when a drag starts, and `null` (a handle not rendered yet) means "no handle".

You can also make only a small element (such as a
[`DragHandleButton`](../../optional-packages/accessibility)) the draggable, and use
[`setCustomNativeDragPreview`](./drag-previews) to show the whole entity as the preview.

### Conditional dragging

`canDrag` is called as a drag is starting: return `false` to block it.

```gts
<template>
  <div {{draggable canDrag=this.canDrag}}>Drag me</div>
</template>
```

Blocking a drag with `canDrag` blocks it for the whole page: Pragmatic calls
`event.preventDefault()`, which cancels the native drag operation, and once a drag has started a
child draggable cannot opt out and let a parent draggable be dragged instead. To disable a child
draggable but keep its parent draggable, don't register the child at all. A dynamic modifier does
that:

```gts
<template>
  <div {{draggable}}>
    Parent
    <div {{(if @isDraggingEnabled (modifier draggable))}}>
      Child: only draggable when enabled
    </div>
  </div>
</template>
```

## Data for external consumers

`getInitialDataForExternal` attaches native data (keyed by media type) that other windows and
applications can read when the user drops there:

```gts
<template>
  <div
    {{draggable
      getInitialData=this.getInitialData
      getInitialDataForExternal=this.getInitialDataForExternal
    }}
  >{{@task.description}}</div>
</template>
```

```ts
import { formatURLsForExternal } from '@atlaskit/pragmatic-drag-and-drop/utils/format-urls-for-external';

// in the component class
getInitialData = () => ({ taskId: this.args.task.id });
getInitialDataForExternal = () => ({
  'text/plain': this.args.task.description,
  'text/uri-list': formatURLsForExternal([this.args.task.url, this.args.task.otherUrl]),
});
```

`formatURLsForExternal(urls: string[]): string` (from
`@atlaskit/pragmatic-drag-and-drop/utils/format-urls-for-external`) formats several URLs for
`"text/uri-list"`.

::: warning
Data attached for external consumers can be read by _any_ external consumer the user drops on. Do
not expose private data.
:::

External data does not trigger the [external adapter](./external) in the window where the drag
started, but it does in other windows (including `<iframe>`s). See also
[custom media types](./external#custom-media-types).

## Drop target for elements

A [drop target](../drop-targets) for draggable elements. Its default `dropEffect` is `"move"`;
override it with `getDropEffect`.

```gts
import { dropTargetForElements } from 'ember-pragmatic-dnd';

const log = () => console.log('Something started dragging in me!');

<template>
  <div {{dropTargetForElements onDragStart=log}}>Drop here</div>
</template>
```

All arguments are on the [drop targets](../drop-targets#arguments) page.

## Monitor for elements

A [monitor](../monitors) for element drags. It lives as long as its owner and returns a tracked
`MonitorState`:

```ts
import { monitorForElements } from 'ember-pragmatic-dnd';

export default class Board extends Component {
  monitor = monitorForElements(this, {
    onDragStart: () => console.log('Dragging an element'),
  });
}
```

## Unregistered elements

Any `HTMLElement` becomes natively draggable with `draggable="true"`, and `<a>` and `<img>` elements
are draggable by default. The element adapter only handles elements registered with
`{{draggable}}`; other draggable elements on the page do not activate it. To make a link or an image
start an element drag, register it:

```gts
<template>
  <a href="/home" {{draggable getInitialData=this.getInitialData}}>Home</a>
</template>
```

- To stop the browser from making links and images draggable, set `draggable="false"` on them.
- Browsers attach native data when a link or image is dragged (`"text/uri-list"` and
  `"text/plain"` for a link). Registering it does not change that; use `getInitialDataForExternal`
  to override or add values.
- Browsers also generate their own drag preview for links and images. Control it like any other
  [drag preview](./drag-previews).

## `blockDraggingToIFrames`

An optional helper that stops the user from dragging into `<iframe>` elements, for example while
resizing, when the layout shifts around during a drag:

```gts
import Component from '@glimmer/component';
import { modifier } from 'ember-modifier';
import { draggable } from 'ember-pragmatic-dnd';
import { blockDraggingToIFrames } from '@atlaskit/pragmatic-drag-and-drop/utils/block-dragging-to-iframes';

export default class Resizer extends Component {
  // returns its cleanup function, which the modifier calls on teardown
  blockIFrames = modifier((element: HTMLElement) => blockDraggingToIFrames({ element }));

  <template>
    <div {{this.blockIFrames}} {{draggable}}></div>
  </template>
}
```

- It sets `pointer-events: none !important` on every `<iframe>` for the duration of a drag that
  starts from `element`.
- An `<iframe>` is re-enabled when that drag ends, not when the cleanup function is called.
- `<iframe>`s added during a drag are not blocked.

## Types

You rarely need these explicitly, but they are re-exported from `ember-pragmatic-dnd`:

```ts
import type {
  // what is being dragged: { element, dragHandle, data }
  ElementDragPayload,
  // base event payload: { location, source }, and the payload of each event
  ElementEventBasePayload,
  ElementEventPayloadMap,
  // drop target events add `self: DropTargetRecord`
  ElementDropTargetEventBasePayload,
  ElementDropTargetEventPayloadMap,
  // arguments of canDrag/getInitialData, of canDrop/getData/getDropEffect/getIsSticky,
  // and of canMonitor
  ElementGetFeedbackArgs,
  ElementDropTargetGetFeedbackArgs,
  ElementMonitorGetFeedbackArgs,
  // upstream's options objects, and the modifiers' named args
  DraggableArgs,
  DraggableModifierArgs,
  ElementDropTargetArgs,
  ElementDropTargetModifierArgs,
  ElementMonitorArgs,
} from 'ember-pragmatic-dnd';
```

```ts
type ElementDragPayload = {
  element: HTMLElement;
  dragHandle: Element | null;
  data: Record<string, unknown>;
};

type ElementDropTargetGetFeedbackArgs = {
  /** The user's current input */
  input: Input;
  /** What is being dragged */
  source: ElementDragPayload;
  /** This drop target's element */
  element: Element;
};

type ElementMonitorGetFeedbackArgs = {
  /** Where the drag started */
  initial: DragLocation;
  source: ElementDragPayload;
};
```

Types shared by all adapters (`DropTargetRecord`, `DragLocationHistory`, `Input`, ...) are on the
[utilities](../utilities#types) page.

## Further reading

- [Drag previews](./drag-previews): control what the user drags around
- [Typing data](../recipes/typing-data): better types for `data`
- [Tracked state](../tracked-state): `DraggableState` and `DropTargetState`

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package/adapters/element/about) (Apache-2.0).
