---
title: Drop targets
description: Elements that dragged entities can be dropped on, their arguments (getData, canDrop, getDropEffect, getIsSticky), stickiness and nesting.
---

# Drop targets

A drop target is an element that something being dragged can be dropped on. Each
[adapter](./index#adapters) has its own drop target, so there are different drop targets for
different kinds of dragged entities (elements, text selections, files and other external data).

## Basic usage

Drop targets are modifiers:

```gts
import { dropTargetForElements } from 'ember-pragmatic-dnd';
import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external';

<template>
  <div {{dropTargetForElements}}>Drop elements on me!</div>
  <div {{dropTargetForExternal}}>Drop files on me!</div>
</template>
```

The modifier registers the drop target when the element is inserted and removes it when the element
is removed.

## Rules

- A drop target is for one kind of entity: `dropTargetForElements` accepts elements,
  `dropTargetForExternal` accepts external data such as files.
- One element can be a drop target for several kinds of entity:

  ```gts
  <template>
    {{! ✅ a drop target for elements and for files }}
    <div {{dropTargetForElements}} {{dropTargetForExternal}}></div>
  </template>
  ```

- One element cannot be two drop targets for the _same_ kind of entity (a warning is logged):

  ```gts
  <template>
    {{! ❌ two element drop targets on one element }}
    <div {{dropTargetForElements}} {{dropTargetForElements}}></div>
  </template>
  ```

- Drop targets can be nested.

  ```gts
  <template>
    <div {{dropTargetForElements}}>
      <div {{dropTargetForElements}}></div>
    </div>
  </template>
  ```

- During a drag you can add drop targets, remove them, remount them, and change their size. A drop
  target removed and added again on the same element during a drag is treated as the same drop
  target (no change event fires), so an `{{#each}}` that re-renders mid-drag is fine.

## Arguments

The modifiers take upstream's options as named args, without `element` (the element the modifier is
on), plus `state`:

| Arg | |
|---|---|
| `getData` | data to associate with the drop target |
| `canDrop` | whether the drop target can be dropped on |
| `getDropEffect` | the drop effect (cursor) while over the drop target |
| `getIsSticky` | whether the drop target stays active after the user leaves it |
| `onGenerateDragPreview`, `onDragStart`, `onDrag`, `onDropTargetChange`, `onDrop` | [events](./events) |
| `onDragEnter`, `onDragLeave` | [derived events](./events#derived-events-ondragenter-and-ondragleave) |
| `state` | a [`DropTargetState`](./tracked-state#droptargetstate-tdata-dragtype), kept current while dragged over |

Every arg is read when Pragmatic needs it, not copied at registration. Since `getData`, `canDrop`,
`getDropEffect` and `getIsSticky` are called repeatedly during a drag, a new function passed
mid-drag (or one that reads tracked state) is used from the next call.

### `getData`

```ts
getData?: (args: GetFeedbackArgs) => Record<string | symbol, unknown>;
```

Returns the data to attach to the drop target. Keep it _pure_ (same input, same output).

```gts
<template>
  <div {{dropTargetForElements getData=this.getData}}></div>
</template>
```

```ts
getData = () => ({ columnId: this.args.column.id });
```

`getData` is called repeatedly while the user drags over the drop target, so optional packages can
add information to it (such as the closest edge from the [hitbox package](../optional-packages/hitbox)).
If it is expensive, use [`once`](./utilities#once). To type the data you read elsewhere, see
[typing data](./recipes/typing-data).

### `canDrop`

```ts
canDrop?: (args: GetFeedbackArgs) => boolean;
```

Returning `false` blocks dropping on this drop target. It does not block its parent or child drop
targets: each drop target that should refuse a drop must return `false` itself.

The lookup for drop targets starts at the deepest element under the user and searches upwards. A
drop target whose `canDrop` returns `false` is skipped, and the search continues upwards.

`canDrop` is called repeatedly while the drop target is dragged over, so you can change your mind
during a drag, even after the drop target was entered (for example, once a permission check
resolves).

```ts
// only allow cards to be dropped here
canDrop = ({ source }: ElementDropTargetGetFeedbackArgs) => source.data.type === 'card';
```

```ts
type GetFeedbackArgs = {
  input: Input;
  source: SourcePayload; // different for each adapter
  element: Element;
};
```

### `getDropEffect`

```ts
getDropEffect?: (args: GetFeedbackArgs) => 'copy' | 'link' | 'move';
```

The `dropEffect` controls the cursor while over the drop target. The default depends on the adapter
(`"move"` for elements, `"copy"` for external data and text selections). It is called repeatedly, so
it can change during a drag. With nested drop targets, the innermost drop target's `dropEffect`
wins, even when it is the default one.

```gts
import { dropTargetForElements } from 'ember-pragmatic-dnd';

const link = () => 'link' as const;

<template>
  <div {{dropTargetForElements getDropEffect=link}}></div>
</template>
```

See the [cursor guide](../web-platform-design-constraints#cursors) for what each drop effect looks
like.

### `getIsSticky`

```ts
getIsSticky?: (args: GetFeedbackArgs) => boolean;
```

Drop targets are normally based on where the pointer is. A _sticky_ drop target stays active after
the user leaves it, which helps keep a selection while the user is in the gaps between drop
targets. `getIsSticky` is called repeatedly while the drop target is no longer dragged over.

```ts
// always sticky
getIsSticky = () => true;
// only sticky while dragging something authored by Alex
getIsSticky = ({ source }: ElementDropTargetGetFeedbackArgs) => source.data.author === 'Alex';
```

In this demo the list and its items are sticky: drag an item, then move into the area beside the
list. The list and the last item stay the current drop targets.

<EmberDemo name="core/stickiness" />

#### The stickiness algorithm

A drop target that the user is no longer over stays "dragged over" when all of these hold:

- it is still mounted
- its `canDrop` returns `true`
- its `getIsSticky` returns `true`
- its parent drop target is unchanged

In these scenarios `[B, A]` lists the drop targets dragged over, innermost first:

| Change | Result | |
|---|---|---|
| `[A(sticky)]` → `[]` | `[A]` | |
| `[B(sticky), A(sticky)]` → `[]` | `[B, A]` | |
| `[C, B(sticky), A(sticky)]` → `[]` | `[B, A]` | |
| `[A(sticky)]` → `[B]` | `[B]` | |
| `[B(sticky), A]` → `[A]` | `[B, A]` | |
| `[B, A(sticky)]` → `[A]` | `[A]` | |
| `[B(sticky), A]` → `[X]` | `[X]` | |
| `[B(sticky), A]` → `[]` | `[]` | |
| `[B(sticky), A(sticky)]` → `[X]` | `[X]` | |
| `[A(sticky)]` → `[]`, `A.canDrop()` returns `false` | `[]` | not kept when it can no longer be dropped on |
| `[A(sticky)]` → `[]`, `A.getIsSticky()` returns `false` | `[]` | not kept when no longer sticky |
| `[A(sticky)]` → `[]`, `A` is unmounted | `[]` | not kept when unmounted |

Also:

- When the pointer leaves the `window`, no drop target is dragged over, sticky or not.
- A drop target kept by stickiness does not recompute its `data` (`getData`) or `dropEffect`
  (`getDropEffect`): the last values from when it was dragged over are kept.

## Nested drop targets

The drop targets being dragged over are found from the deepest one upwards (bubble ordering), up to
the document root. A drop target whose `canDrop` returns `false` is skipped and the search
continues:

- `[]` → `[B, A(blocked)]` results in `[B]`
- `[]` → `[C, B(blocked), A]` results in `[C, A]`

### Handling `onDrop` for nested drop targets

On a drop, every drop target being dragged over gets `onDrop`. To tell in a parent's `onDrop`
whether a child drop target was dropped on, use the fact that `location.current.dropTargets` is
bubble ordered (innermost first):

```ts
onDrop = ({ location, self }: ElementDropTargetEventBasePayload) => {
  // `self` first: no inner drop target was dropped on
  if (location.current.dropTargets[0]?.element === self.element) {
    this.action1();
    return;
  }
  // an inner drop target was dropped on
  this.action2();
};
```

With `state=`, `DropTargetState.isInnermost` gives the same answer in templates.

## Related

- [Tracked state](./tracked-state): `DropTargetState`
- [Events](./events): what fires on drop targets and when
- [Isolating experiences](./recipes/isolating-experiences): limit what can be dropped where

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package/drop-targets) (Apache-2.0).
