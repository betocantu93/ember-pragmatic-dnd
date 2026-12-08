---
title: Tracked state
description: DraggableState, DropTargetState and MonitorState, tracked objects that keep templates current during a drag.
---

# Tracked state

Upstream's examples keep per-item state (`idle`, `preview`, `is-dragging`, the closest edge) and
update it from drag callbacks. In Ember, pass a state object and read it in the template:

```gts
import { draggable, dropTargetForElements, DraggableState, DropTargetState } from 'ember-pragmatic-dnd';
import { attachClosestEdge, extractClosestEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge';
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';

export default class Card extends Component {
  drag = new DraggableState();
  drop = new DropTargetState();

  get closestEdge() {
    return this.drop.data ? extractClosestEdge(this.drop.data) : null;
  }

  getData = ({ input, element }) =>
    attachClosestEdge({ id: this.args.card.id }, { input, element, allowedEdges: ['top', 'bottom'] });

  <template>
    <div class="card {{if this.drag.isDragging 'dragging'}}"
      {{draggable getInitialData=this.getInitialData state=this.drag}}
      {{dropTargetForElements getData=this.getData state=this.drop}}
    >
      {{@card.title}}
      {{#if this.closestEdge}}<DropIndicator @edge={{this.closestEdge}} @gap="8px" />{{/if}}
    </div>
  </template>
}
```

You can still pass your own callbacks alongside `state=`: both run.

## `DraggableState<TData>`

| Field | Type | Meaning |
|---|---|---|
| `status` | `'idle' \| 'preview' \| 'dragging'` | `preview` while the browser takes the drag image, `dragging` after `onDragStart` |
| `isDragging` | `boolean` | `status !== 'idle'` |
| `data` | `TData \| null` | what `getInitialData()` returned, during the drag |
| `dropTargets` | `DropTargetRecord[]` | drop targets under the user, innermost first |
| `location` | `DragLocationHistory \| null` | as of the last lifecycle event |

## `DropTargetState<TData, DragType>`

| Field | Meaning |
|---|---|
| `isDraggedOver` | the user is over this target (or a child target) |
| `isInnermost` | this target is the innermost one under the user |
| `source` | what is being dragged |
| `data` | this target's data as upstream built it (`self.data`), including what a hitbox attached |
| `dropEffect` | this target's drop effect |

`data` is refreshed while dragging over only when one of its values changed, so a closest edge that
stays `top` causes no re-render.

## `MonitorState<DragType>`

Returned by `monitorForElements(this, ...)`, `monitorForExternal(this, ...)` and
`monitorForTextSelection(this, ...)`: `isDragging`, `source`, `dropTargets`, `location`.

## When state changes

Only on lifecycle events (preview, start, drop target change, drop) and, for drop targets, when the
data changed. Never once per pointer move. On a [1,000-card board](../examples/performance) a drag
across 40 cards re-renders only the cards whose indicator appears or disappears.

## Typing data

`TData` is a declaration of what your `getInitialData()` / `getData()` return. Upstream's data is
`Record<string, unknown>`; in callbacks, narrow `source.data` with a type guard
([Typing data](./recipes/typing-data)).
