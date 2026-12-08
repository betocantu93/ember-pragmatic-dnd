---
title: Hitbox
description: Attach interaction information (list item instructions, closest edge, tree item instructions) to a drop target's data, with the framework-agnostic hitbox package.
---

# Hitbox

`@atlaskit/pragmatic-drag-and-drop-hitbox` attaches interaction information to a drop target's
data. It is plain functions over data, with no view library, so Ember uses it directly: call it from
the `getData` you pass to `{{dropTargetForElements}}`.

```bash
pnpm add @atlaskit/pragmatic-drag-and-drop-hitbox
```

- **[List item](#list-item)**: which operation (`"reorder-before"`, `"combine"` or
  `"reorder-after"`) applies to an item in a vertical or horizontal list, including trees.
- **[Closest edge](#closest-edge)**: the edge (`"top"`, `"right"`, `"bottom"`, `"left"`) of the drop
  target closest to the pointer.
- **[Tree item](#tree-item)**: (use [list item](#list-item) instead) the operation for a tree item.

The hitbox functions rely on `getData` being called repeatedly during a drag, with the current
`input`. Read the result back with the matching `extract*` function, from `self.data` in an event or
from [`DropTargetState.data`](../core-package/tracked-state#droptargetstate-tdata-dragtype), which is
only updated when the result changes.

## List item

The list item hitbox gives rich information for items laid out one after another. It also works for
nested structures such as trees: think of each level as a separate list.

An item supports _up to_ three outcomes: `"reorder-before"`, `"reorder-after"` and `"combine"`. Each
operation is `"not-available"` (the default), `"available"`, or `"blocked"` (like available, but
shown with warning colors).

```ts
type Operation = 'reorder-before' | 'reorder-after' | 'combine';

// the operation that applies, and whether it is blocked
type Instruction = {
  operation: Operation;
  blocked: boolean;
};
```

```gts
import Component from '@glimmer/component';
import {
  dropTargetForElements,
  DropTargetState,
  type ElementDropTargetGetFeedbackArgs,
} from 'ember-pragmatic-dnd';
import { attachInstruction, extractInstruction } from '@atlaskit/pragmatic-drag-and-drop-hitbox/list-item';
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/list-item';

export default class Item extends Component<{ Args: { id: string } }> {
  drop = new DropTargetState();

  getData = ({ input, element }: ElementDropTargetGetFeedbackArgs) =>
    attachInstruction(
      // your own data
      { itemId: this.args.id },
      {
        input,
        element,
        operations: {
          'reorder-before': 'available',
          'reorder-after': 'available',
          combine: 'available',
        },
      },
    );

  get instruction() {
    return this.drop.data ? extractInstruction(this.drop.data) : null;
  }

  <template>
    <div class="item" {{dropTargetForElements getData=this.getData state=this.drop}}>
      {{@id}}
      {{#if this.instruction}}
        <DropIndicator @instruction={{this.instruction}} />
      {{/if}}
    </div>
  </template>
}
```

In a monitor or a drop target's `onDrop`, read it with `extractInstruction(target.data)`.

### Behavior

The hitbox adjusts to the operations that are available or blocked:

| Available operations | Before the start edge | Start of the item | Middle | End of the item | After the end edge |
|---|---|---|---|---|---|
| all three | reorder-before | first 1/4: reorder-before | middle 1/2: combine | last 1/4: reorder-after | reorder-after |
| reorder-before, reorder-after | reorder-before | first 1/2: reorder-before | | last 1/2: reorder-after | reorder-after |
| reorder-before, combine | reorder-before | first 1/4: reorder-before | rest: combine | | combine |
| reorder-after, combine | combine | first 3/4: combine | | last 1/4: reorder-after | combine |
| only one (e.g. combine) | combine | combine | combine | combine | combine |
| none (or only blocked) | `null` | `null` | `null` | `null` | `null` |

### Preventing operations

Set an operation to `"not-available"`, or leave it out (the default). The hitbox adjusts to the
operations that remain.

```ts
attachInstruction(data, {
  input,
  element,
  operations: {
    'reorder-before': 'available',
    'reorder-after': 'not-available', // no longer available
  },
});
```

### Blocking operations

Sometimes an operation is not permitted _right now_: Confluence draft pages, for example, cannot be
the target of a drag until they are published. Marking it `"blocked"` makes that explicit: the
instruction has `blocked: true`, and the [drop indicator](./drop-indicator#list-item) draws it in a
warning color.

```ts
attachInstruction(data, { input, element, operations: { combine: 'blocked' } });
```

### Vertical and horizontal lists

Pass the list's `axis`: `"vertical"` (default) or `"horizontal"`.

```ts
attachInstruction(data, {
  input,
  element,
  axis: 'horizontal',
  operations: { 'reorder-before': 'available', 'reorder-after': 'available' },
});
```

### Trees

The list item hitbox works well for trees:

- treat each level of the tree as a separate list
- enable whichever operations you like
- don't allow `"reorder-after"` on an expanded item (the item's first child comes after it)

There are no utilities specific to the list item hitbox: `"combine"` needs decisions about what the
state update should be. For `"reorder-before"` and `"reorder-after"`, use the core
[`reorder`](../core-package/utilities#reorder) utility.

## Closest edge

The closest edge of a drop target, for reordering and moving. `attachClosestEdge` adds it to your
data under a private `Symbol`, and `extractClosestEdge` reads it back with the right type.

```ts
type Edge = 'top' | 'right' | 'bottom' | 'left';
```

```gts
import Component from '@glimmer/component';
import {
  dropTargetForElements,
  DropTargetState,
  type ElementDropTargetGetFeedbackArgs,
} from 'ember-pragmatic-dnd';
import { attachClosestEdge, extractClosestEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge';
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';

export default class Card extends Component<{ Args: { id: string } }> {
  drop = new DropTargetState();

  getData = ({ input, element }: ElementDropTargetGetFeedbackArgs) =>
    attachClosestEdge(
      { itemId: this.args.id },
      // the edges the user can be closest to
      { input, element, allowedEdges: ['top', 'bottom'] },
    );

  get closestEdge() {
    return this.drop.data ? extractClosestEdge(this.drop.data) : null;
  }

  <template>
    <div class="card" {{dropTargetForElements getData=this.getData state=this.drop}}>
      {{@id}}
      {{#if this.closestEdge}}
        <DropIndicator @edge={{this.closestEdge}} @gap="8px" />
      {{/if}}
    </div>
  </template>
}
```

### Utilities

#### `getReorderDestinationIndex`

With indicators drawn between items, the final index of a dropped item depends on which edge of the
target was closest. `getReorderDestinationIndex` works it out:

```ts
import { getReorderDestinationIndex } from '@atlaskit/pragmatic-drag-and-drop-hitbox/util/get-reorder-destination-index';

// list: ['A', 'B', 'C']
// A dropped on the left of B: A stays where it is
getReorderDestinationIndex({
  startIndex: 0,
  indexOfTarget: 1,
  closestEdgeOfTarget: 'left',
  axis: 'horizontal',
}); // 0

// A dropped on the right of B: A goes after B, ['B', 'A', 'C']
getReorderDestinationIndex({
  startIndex: 0,
  indexOfTarget: 1,
  closestEdgeOfTarget: 'right',
  axis: 'horizontal',
}); // 1
```

#### `reorderWithEdge`

Reorders an array taking the closest edge into account (with `getReorderDestinationIndex` and the
core `reorder`):

```ts
import { reorderWithEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/util/reorder-with-edge';

reorderWithEdge({
  list: ['A', 'B', 'C'],
  startIndex: 0,
  indexOfTarget: 1,
  closestEdgeOfTarget: 'left',
  axis: 'horizontal',
}); // ['A', 'B', 'C']: no change

reorderWithEdge({
  list: ['A', 'B', 'C'],
  startIndex: 0,
  indexOfTarget: 1,
  closestEdgeOfTarget: 'right',
  axis: 'horizontal',
}); // ['B', 'A', 'C']
```

A typical monitor:

```ts
monitor = monitorForElements(this, {
  onDrop: ({ source, location }) => {
    const target = location.current.dropTargets[0];
    if (!target || !isItemData(source.data) || !isItemData(target.data)) return;
    this.items = reorderWithEdge({
      list: this.items,
      startIndex: this.items.indexOf(source.data.item),
      indexOfTarget: this.items.indexOf(target.data.item),
      closestEdgeOfTarget: extractClosestEdge(target.data),
      axis: 'vertical',
    });
  },
});
```

## Tree item

::: warning
Use the more flexible [list item](#list-item) hitbox instead: it also works for trees.
:::

The tree item hitbox tells what should happen when a tree item is dropped:

- **reorder-above**: move the dragged item above the target item
- **reorder-below**: move it below the target item
- **make-child**: make it a child of the target item
- **reparent**: move it up to a parent level of the target item

Any of them can be blocked. The result depends on the pointer position, the target's current level
and its mode: `"standard"`, `"expanded"` (its children are shown below it), or `"last-in-group"`
(the last item of its level, where dragging further left reparents to outer levels, one
`indentPerLevel` at a time).

```ts
type ItemMode = 'standard' | 'expanded' | 'last-in-group';

type Instruction =
  | { type: 'reorder-above'; currentLevel: number; indentPerLevel: number }
  | { type: 'reorder-below'; currentLevel: number; indentPerLevel: number }
  | { type: 'make-child'; currentLevel: number; indentPerLevel: number }
  | { type: 'reparent'; currentLevel: number; indentPerLevel: number; desiredLevel: number }
  | { type: 'instruction-blocked'; desired: Exclude<Instruction, { type: 'instruction-blocked' }> };
```

```ts
import { attachInstruction, extractInstruction } from '@atlaskit/pragmatic-drag-and-drop-hitbox/tree-item';

getData = ({ input, element }: ElementDropTargetGetFeedbackArgs) =>
  attachInstruction(
    { itemId: this.args.item.id },
    {
      input,
      element,
      currentLevel: this.args.level,
      indentPerLevel: 20,
      mode: this.mode,
      // instructions to block
      block: ['reorder-below'],
    },
  );

onDrag = ({ self }: ElementDropTargetEventBasePayload) => {
  const instruction = extractInstruction(self.data);
};
```

Draw it with the [tree item drop indicator](./drop-indicator#tree-item).

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/optional-packages/hitbox/about) (Apache-2.0).
