---
title: Events
description: The events of a drag operation (onGenerateDragPreview, onDragStart, onDrag, onDropTargetChange, onDrop), their payloads, ordering and how cancelling works.
---

# Events

Events fire based on what the user does, on the pieces involved in the interaction (the draggable,
drop targets and monitors). To listen to every event for one kind of dragged entity, use a
[monitor](./monitors).

In Ember, pass event handlers to the modifiers as named args, and to monitors in their args object:

```gts
<template>
  <div {{draggable onDragStart=this.onDragStart onDrop=this.onDrop}}></div>
</template>
```

If all you need is to know what is dragging and where, the [tracked state](./tracked-state) classes
are updated from these events for you.

## Available events

- `onGenerateDragPreview`: a drag is about to start. Changes you make now show in the drag preview.
- `onDragStart`: a drag has started. Changes you make now _don't_ show in the drag preview.
- `onDropTargetChange`: the drop targets being dragged over changed.
- `onDrag` (_throttled_): frequent updates during a drag with the latest input.
- `onDrop`: the drag operation finished.

### Derived events on drop targets

- `onDragEnter` (derived from `onDropTargetChange`): the drop target is being entered.
- `onDragLeave` (derived from `onDropTargetChange`): the drop target is being left.

These are not separate events in the system: they travel along with `onDropTargetChange`. If a drop
target needs to know about changes in its child drop targets, use `onDropTargetChange`.

## Event ordering

All events flow through the system the same way:

1. the drag source (such as a draggable), if any
2. drop targets, innermost upwards (bubble ordering): `grandChild → child → parent`
3. monitors, in the order they were created

```gts
import Component from '@glimmer/component';
import { draggable, dropTargetForElements, monitorForElements } from 'ember-pragmatic-dnd';

export default class Ordering extends Component {
  monitor = monitorForElements(this, { onDragStart: () => console.log('monitor:start') });
  draggableStart = () => console.log('draggable:start');
  dropTargetStart = () => console.log('dropTarget:start');

  <template>
    <div
      {{draggable onDragStart=this.draggableStart}}
      {{dropTargetForElements onDragStart=this.dropTargetStart}}
    >Drag me</div>
  </template>
}

// after a drag starts:
// 'draggable:start'
// 'dropTarget:start'
// 'monitor:start'
```

## Shared event payload

Every event receives this base data; some events add more, and drop targets add `self`.

```ts
import type { Input, DragLocation, DragLocationHistory } from '@atlaskit/pragmatic-drag-and-drop/types';
```

```ts
type Input = {
  // user input
  altKey: boolean;
  button: number;
  buttons: number;
  ctrlKey: boolean;
  metaKey: boolean;
  shiftKey: boolean;
  // coordinates
  clientX: number;
  clientY: number;
  pageX: number;
  pageY: number;
};

type DragLocation = {
  /** The user's input at a point in time */
  input: Input;
  /** The drop targets dragged over, innermost first: [grandChild, child, parent] */
  dropTargets: DropTargetRecord[];
};

type DragLocationHistory = {
  /** Where the drag started */
  initial: DragLocation;
  /** Where the user is now */
  current: DragLocation;
  /**
   * What `current` was in the previous event: handy in `onDropTargetChange` (and
   * `onDragEnter`/`onDragLeave`) to see what changed. In `onGenerateDragPreview` and
   * `onDragStart`, `previous` equals `current`, so `previous.dropTargets` is `[]` in `onDragStart`.
   */
  previous: Pick<DragLocation, 'dropTargets'>;
};

// each adapter has its own `source` (see the adapter pages)
type BaseEventPayload = {
  location: DragLocationHistory;
  source: DragType['payload'];
};
```

## Convenience data for drop targets

Drop targets of every adapter add `self` (a `DropTargetRecord`) to their events: the drop target's
own element, data and drop effect. You could find it in `location.current.dropTargets`, but having it
inline is convenient.

```ts
type DropTargetRecord = {
  element: Element;
  // from getData()
  data: Record<string | symbol, unknown>;
  // from getDropEffect()
  dropEffect: Exclude<DataTransfer['dropEffect'], 'none'>;
};
```

```gts
import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external';
import type { ExternalDropTargetEventBasePayload } from '@atlaskit/pragmatic-drag-and-drop/adapter/external-adapter-types';

const getData = () => ({ name: 'Alex' });
const getDropEffect = () => 'move' as const;
const onDragEnter = ({ self }: ExternalDropTargetEventBasePayload) => {
  console.log(self.element); // the div
  console.log(self.data); // { name: 'Alex' }
  console.log(self.dropEffect); // 'move'
};

<template>
  <div {{dropTargetForExternal getData=getData getDropEffect=getDropEffect onDragEnter=onDragEnter}}></div>
</template>
```

`DropTargetState.data` and `DropTargetState.dropEffect` hold `self.data` and `self.dropEffect` while
the drop target is dragged over.

## External drag sources

When the user first drags something from outside the browser window (such as a file) into the page,
Pragmatic drag and drop considers it the _start_ of a drag operation. The drag _finishes_ when the
user drags it out of the window again. So every kind of entity follows the same event lifecycle.

## `onGenerateDragPreview`

Make the DOM changes you want reflected in the [drag preview](./adapters/drag-previews).

```ts
BaseEventPayload & {
  // the native setDragImage, if you want it. Prefer the drag preview helpers.
  // https://developer.mozilla.org/en-US/docs/Web/API/DataTransfer/setDragImage
  nativeSetDragImage: DataTransfer['setDragImage'] | null;
};
```

Fires on the drag source, then on the drop targets the source is in (innermost upwards), then on
monitors. `DraggableState.status` is `"preview"` from this event until `onDragStart`.

## `onDragStart`

The drag has started. DOM changes now are not captured in the drag preview. Fires on the drag
source, then on the drop targets the source is in (innermost upwards), then on monitors.

## `onDrag`

A throttled update of where the user is dragging, for high fidelity experiences such as drawing.
Native `dragover` events are throttled with `requestAnimationFrame`, so `onDrag` fires at most once
per frame (about 60 times a second).

Fires on the drag source, then on the drop targets _currently_ dragged over (innermost outwards),
then on monitors. To get every `onDrag` regardless of which drop targets are dragged over, use a
monitor.

`onDrag` fires constantly. Keep handlers cheap, and avoid writing tracked state unless a value
really changed (the built-in state classes only write on change).

## `onDropTargetChange`

Fires when the drop targets being dragged over change. In a single native event, drop targets can
be left, entered, or the hierarchy can change (for example, a parent drop target added during a drag).

Order: the drag source, then all _previous_ drop targets (innermost outwards), then any **new**
current drop targets (innermost outwards), then monitors.

Going from `[B, A]` to `[C, A]`:

- `onDropTargetChange` fires on the draggable
- `onDropTargetChange` fires on `B`
- `onDropTargetChange` fires on `A`
- _then on the newly added drop targets, in bubble order:_
- `onDropTargetChange` fires on `C`
- `onDropTargetChange` fires on monitors

Going from `[B, A]` to `[D, C]`: the draggable, `B`, `A`, then `D`, `C`, then monitors.

### Derived events: `onDragEnter` and `onDragLeave`

The most common question a drop target asks is "am I being dragged over?". So `onDragEnter` and
`onDragLeave` are called on a drop target, when needed, as it receives `onDropTargetChange`.

Going from `[B, A]` to `[C, A]`:

- `onDropTargetChange` on the draggable
- `onDropTargetChange` on `B`, then `onDragLeave` on `B`
- `onDropTargetChange` on `A`
- `onDropTargetChange` on `C`, then `onDragEnter` on `C`
- `onDropTargetChange` on monitors

Going from `[B, A]` to `[D, C]`:

- `onDropTargetChange` on the draggable
- `onDropTargetChange` then `onDragLeave` on `B`, then on `A`
- `onDropTargetChange` then `onDragEnter` on `D`, then on `C`
- `onDropTargetChange` on monitors

`DropTargetState.isDraggedOver` follows these events.

## `onDrop`

The drag operation finished, however it finished: an explicit drop, a cancel, recovery from an
error, and so on. The platform does not let us tell apart a drop on no drop target, a cancel, or a
drop in another application, so `onDrop` only says the drag ended. `location.current` holds the final
drop targets.

Fires on the drag source, then on every drop target in `location.current.dropTargets` (innermost
upwards), then on monitors.

Drags that started inside the window ([element](./adapters/element) and
[text selection](./adapters/text-selection) adapters) finish when the drag operation finishes, which
can be while the user is outside the window. Drags that started outside the window
([external adapter](./adapters/external)) finish when the user leaves the window.

## Cancelling

If the user is over drop targets when a drag is cancelled, those drop targets are cleared with an
`onDropTargetChange` first, as the browser's own drag and drop does.

The user drags over `[B, A]`, then cancels:

1. `onDropTargetChange`: on the source, on `B` (then `onDragLeave` on `B`), on `A` (then
   `onDragLeave` on `A`), on monitors
2. `onDrop`: on the source, on monitors. `onDrop` does not fire on `B` or `A`: they are no longer
   dragged over.

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package/events) (Apache-2.0).
