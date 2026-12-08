---
title: Virtualization
description: What to know about the web platform to use Pragmatic drag and drop with virtualized (windowed) lists in Ember.
---

# Virtualization

Virtualization (or "windowing") renders only what is visible, a powerful way to handle large data
sets. Pragmatic drag and drop works well with it; this page explains what you need to know about the
web platform to get it right.

This list of 200 items is virtualized with `@tanstack/virtual-core`: drag an item far enough and its
own row is no longer rendered.

<EmberDemo name="documentation/virtual-list" />

## Draggables

It is fine for the dragging element to be removed during a drag, for example when it scrolls out of
view and the virtual list stops rendering it. In Ember that is an `{{#each}}` that no longer renders
the item, which tears down its `{{draggable}}` modifier.

A removed draggable stops receiving [events](../events), and so does its `state=`. So in a virtual
list, listen to events on something that stays rendered during the drag: a
[monitor](../monitors) (its `MonitorState` keeps working) or a [drop target](../drop-targets) on the
list container.

```ts
// the list component outlives its rows
monitor = monitorForElements(this, {
  canMonitor: ({ source }) => isRowData(source.data),
  onDrop: ({ source, location }) => this.move(source.data, location.current.dropTargets[0]),
});
```

When the row of the dragged item is rendered again (scrolled back into view), it is a new element
with a new `{{draggable}}`, which knows nothing about the drag in progress. To style it as "being
dragged", compare its item with the monitor's tracked `this.monitor.source`.

## `onDrop`

Pragmatic drag and drop looks at three things to know that a drag finished:

1. `"drop"`: fires on the innermost valid drop target
2. `"dragend"`: fires on the dragging draggable element
3. other user events (such as `"pointermove"`), which only fire once a drag has finished

With virtualization:

- If the dragging draggable was removed, no `"dragend"` fires (it fires on that element).
- If the user drops on a drop target, the `"drop"` event lets `onDrop` fire immediately.
- If the user does not drop on a drop target _and_ the draggable was removed, Pragmatic has to wait
  for other user input to know the drag ended, so the user must move the pointer a little after
  releasing before `onDrop` fires.

To avoid that, make it easy to always drop on a valid drop target, so the `"drop"` event always
fires: make a large element a drop target, such as the virtual list's container or the page.

```gts
<template>
  <div class="virtual-list" {{dropTargetForElements canDrop=this.isRow}}>
    {{! visible rows only }}
  </div>
</template>
```

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package/recipes/virtualization) (Apache-2.0).
