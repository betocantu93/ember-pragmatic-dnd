---
title: Ember bindings
description: How ember-pragmatic-dnd maps Pragmatic drag and drop's functions to Ember modifiers, owner-bound monitors and tracked state, and where it deliberately differs.
---

# Ember bindings

Every upstream registration returns a cleanup function. The Ember layer ties those registrations to
Ember lifetimes, and otherwise passes upstream's options through unchanged.

## Mapping

| Upstream | Ember | Entry point |
|---|---|---|
| `draggable({ element, ...args })` | `{{draggable ...args}}` | `ember-pragmatic-dnd` |
| `dropTargetForElements({ element, ...args })` | `{{dropTargetForElements ...args}}` | `ember-pragmatic-dnd` |
| `monitorForElements(args)` | `monitorForElements(this, args)` | `ember-pragmatic-dnd` |
| `dropTargetForExternal`, `monitorForExternal` | same names | `ember-pragmatic-dnd/adapter/drop-target-for-external`, `.../monitor-for-external` |
| `dropTargetForTextSelection`, `monitorForTextSelection` | same names | `ember-pragmatic-dnd/adapter/drop-target-for-text-selection`, `.../monitor-for-text-selection` |
| `autoScrollForElements({ element, ...args })` | `{{autoScrollForElements ...args}}` | `ember-pragmatic-dnd/auto-scroll/element` (also `/external`, `/text-selection`) |
| `autoScrollWindowForElements(args)` | `autoScrollWindowForElements(this, args)` | same |
| `unsafeOverflowAutoScrollForElements` | `{{unsafeOverflowAutoScrollForElements getOverflow=...}}` | `ember-pragmatic-dnd/auto-scroll/unsafe-overflow/element` |
| React `DropIndicator` (box, border, list-item, tree-item), `GroupDropIndicator` | Glimmer components, same names | `ember-pragmatic-dnd/drop-indicator/<kind>` |
| React `DragHandleButton`, `DragHandleButtonSmall` | Glimmer components | `ember-pragmatic-dnd/accessibility/drag-handle-button(-small)` |

The entry points mirror upstream's on purpose: the external and text selection adapters attach
listeners to `document` when imported, so an app that only drags elements never loads them.

## Modifiers: register once, read live

Pragmatic keeps the options object you give `draggable()` or `dropTargetForElements()` and reads
`args.canDrop`, `args.getData`, `args.onDrop`... when a drag needs them. The modifiers pass it an
object whose properties read the modifier's current named args. So:

- A modifier registers once, when its element is inserted, and unregisters when it is removed.
  Changing an arg never re-registers (a React effect with dependencies would).
- An arg that is `undefined` is the same as an option you never passed: upstream's defaults apply.
- Define callbacks as arrow-function fields that read `this.args`, and pass them as-is:
  `getData=this.getData`. Using `(fn ...)` works too.
- `dragHandle` is read when a drag starts, so it can come from an element set up after the modifier
  (`null` means no handle).

## Monitors are owned

`monitorForElements(this, args)` registers now and unregisters when `this` (a component, a service,
any destroyable) is destroyed. Once its owner is being destroyed, a monitor gets no more events, even
mid-drag. Upstream copies monitor options at registration, so pass a plain object whose callbacks
read `this`.

## Tracked state

`DraggableState`, `DropTargetState` and `MonitorState` turn Pragmatic's events into tracked fields.
See [Tracked state](./core-package/tracked-state).

## Drag previews

`setCustomNativeDragPreview` calls your `render({ container })` and reads the preview on the next
microtask. Render into the container with a tracked field and `in-element`; Ember renders in time:

```gts
onGenerateDragPreview = ({ nativeSetDragImage }) => {
  setCustomNativeDragPreview({
    nativeSetDragImage,
    render: ({ container }) => {
      this.previewContainer = container;
      return () => (this.previewContainer = null);
    },
  });
};

<template>
  {{#if this.previewContainer}}
    {{#in-element this.previewContainer insertBefore=null}}
      <div class="preview">{{@item.label}}</div>
    {{/in-element}}
  {{/if}}
</template>
```

## Deliberate differences

1. Monitors and window auto-scroll take an owner first and return tracked state (or nothing), not a
   cleanup function.
2. Modifiers never re-register when args change.
3. The drop indicator's line terminal is a `<span>`, not a `::before`: the indicators use inline
   styles, so there is no stylesheet to import.
4. Colors are Atlassian design tokens with fallbacks: `var(--ds-border-selected, #1868DB)`. Apps
   using Atlassian themes get their theme; others get upstream's default look.
5. React's `ref` forwarding becomes `...attributes`: put modifiers straight on `GroupDropIndicator`
   and `DragHandleButton`.

## Supported versions

`ember-source` 5.8 or newer, tested on 5.8, 5.12, 6.4, 6.8 and 6.12 LTS, the latest release, beta and
alpha. `@atlaskit/pragmatic-drag-and-drop` 4.x.
