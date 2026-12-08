---
title: Monitors
description: Listen to every drag operation of one kind, anywhere, with monitors that live as long as their owner and return tracked state.
---

# Monitors

A monitor listens to drag and drop events anywhere, without being tied to an element. Each adapter
has one: `monitorForElements`, `monitorForExternal` and `monitorForTextSelection`.

## Basic usage

Upstream's `monitorFor*(args)` returns a cleanup function. In Ember, pass an owner first (usually
`this`, a component or service); the monitor is removed when the owner is destroyed:

```ts
import Component from '@glimmer/component';
import { monitorForElements } from 'ember-pragmatic-dnd';

export default class App extends Component {
  monitor = monitorForElements(this, {
    onDragStart: () => console.log('I am called whenever any element drag starts'),
  });
}
```

```ts
import { monitorForExternal } from 'ember-pragmatic-dnd/adapter/monitor-for-external';

// in a component or service: listen to every drag that enters the window from outside
fileDrag = monitorForExternal(this, {
  onDragStart: () => console.log('An external drag entered this window'),
});
```

Monitors return a tracked [`MonitorState`](./tracked-state#monitorstate-dragtype) (`isDragging`,
`source`, `dropTargets`, `location`), so a template can react to any drag without callbacks:

```gts
<template>
  <aside class={{if this.monitor.isDragging "highlight-drop-zones"}}>...</aside>
</template>
```

Things to know:

- The monitor is registered immediately, with the args you pass. Upstream copies monitor args, so
  pass a plain object; callbacks that read `this` always see current component state.
- Once its owner is being destroyed, a monitor gets no more events, even in the middle of a drag.
- Register monitors in a field initializer or the constructor, not in a getter or a template
  helper: every call creates a new monitor.

## Conditional monitoring

`canMonitor` decides whether a monitor takes part in a drag operation:

```ts
canMonitor?: (args: MonitorGetFeedbackArgs) => boolean;

type MonitorGetFeedbackArgs = {
  /** Where the drag started */
  initial: DragLocation;
  /** What is being dragged */
  source: DragType['payload'];
};
```

```ts
monitor = monitorForElements(this, {
  canMonitor: ({ source }) => source.data.type === 'card',
  onDragStart: () => console.log('I am only activated when dragging a card!'),
});
```

`canMonitor` is called only once per drag, as the drag starts (or, for a monitor added during a
drag, when it is added, with the drag's _initial_ source and location). Every monitor receives the
same value during a drag; this matters because `source` can change for external drags in `onDrop`
(files become readable).

For more complex checks, filter inside the event handlers:

```ts
monitor = monitorForElements(this, {
  // opt in to the whole drag operation
  canMonitor: ({ source }) => source.data.type === 'card',
  onDrag: ({ location }) => {
    // filter on what changes during the drag
    if (location.current.dropTargets[0]?.data.action === 'delete') {
      console.log('about to delete');
    }
  },
});
```

`MonitorState` only reflects drags the monitor takes part in, so `isDragging` stays `false` for drags
that `canMonitor` rejects.

## Event ordering

All events flow through the system the same way:

1. the drag source (such as a draggable), if any
2. drop targets, innermost upwards (bubble ordering): `grandChild → child → parent`
3. monitors, in the order they were created

Monitors are called in creation order, but with components creating and destroying monitors that
order is hard to reason about. Rely on "monitors are called last", not on the order between
monitors. [More about event ordering](./events#event-ordering).

## Adding monitors during an event

A monitor added during an event (such as `onDragStart`) is not called for that event. This avoids
accidental infinite loops and matches native
[`EventTarget`s](https://developer.mozilla.org/en-US/docs/Web/API/EventTarget), where a listener
added during an event phase is not called in that phase.

For example, a component rendered because a drag started (from a `MonitorState` or
`DraggableState` change) and creating a monitor in its constructor gets the following events, not
the one that caused it to render:

```ts
monitor1 = monitorForElements(this, {
  onGenerateDragPreview: () => {
    // a second monitor, created during `onGenerateDragPreview`
    monitorForElements(this, {
      // not called for the current `onGenerateDragPreview`
      onGenerateDragPreview: () => {},
      // called for subsequent events
      onDragStart: () => {},
    });
  },
});
```

## Every call is a new monitor

Monitors have no key. Each call creates a new, independent monitor, even with the same args object;
destroying one owner removes only its monitors.

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package/monitors) (Apache-2.0).
