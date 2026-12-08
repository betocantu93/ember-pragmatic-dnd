---
title: Drag previews
description: Control what the user drags around, with custom native drag previews rendered by Ember into a container, positioning helpers, or no native preview at all.
---

# Drag previews

A **drag preview** is what the user drags around during a drag operation. There are several ways to
control what it looks like.

## Native drag previews

::: tip
Use **native drag previews** where possible. They perform well (they are not rendered on the main
thread) and can be dragged between applications.
:::

Browsers have a built-in ("native") mechanism to render a drag preview. You can control it in two
ways.

### Approach 1: a custom native drag preview

You can ask the browser to take a picture of another element and use it as the drag preview. There
are some [design constraints](../../web-platform-design-constraints#native-drag-previews) when doing
so.

#### `setCustomNativeDragPreview`

There are many platform gotchas when working with custom native drag previews.
`setCustomNativeDragPreview` covers them, and works with any view layer:

1. It appends a `container` element to `document.body` and calls your `render({ container })`.
2. You render your preview into `container`.
3. After the browser has taken its picture, it calls the cleanup function `render` returned, then
   removes `container`.

You can call `nativeSetDragImage` ([`DataTransfer.setDragImage`](https://developer.mozilla.org/en-US/docs/Web/API/DataTransfer/setDragImage))
directly instead, but `setCustomNativeDragPreview` is recommended.

#### Usage in Ember: `in-element`

Store `container` in a tracked field and render your preview into it with `in-element`. Your preview
keeps the component's context (args, services). Ember's render runs in a microtask queued before
Pragmatic reads the preview, so the preview is in the container in time.

```gts
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { draggable, type ElementEventPayloadMap } from 'ember-pragmatic-dnd';
import { setCustomNativeDragPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/set-custom-native-drag-preview';
import { pointerOutsideOfPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/pointer-outside-of-preview';

export default class Item extends Component<{ Args: { label: string } }> {
  @tracked previewContainer: HTMLElement | null = null;

  onGenerateDragPreview = ({
    nativeSetDragImage,
  }: ElementEventPayloadMap['onGenerateDragPreview']) => {
    setCustomNativeDragPreview({
      nativeSetDragImage,
      getOffset: pointerOutsideOfPreview({ x: '16px', y: '8px' }),
      render: ({ container }) => {
        this.previewContainer = container;
        // called once the browser has taken its picture (you could also clear it in onDragStart)
        return () => (this.previewContainer = null);
      },
    });
  };

  <template>
    <div {{draggable onGenerateDragPreview=this.onGenerateDragPreview}}>Drag me</div>

    {{#if this.previewContainer}}
      {{#in-element this.previewContainer insertBefore=null}}
        <div class="preview">{{@label}}</div>
      {{/in-element}}
    {{/if}}
  </template>
}
```

The [List example](../../examples/list) uses this technique.

#### Usage with plain DOM

`render` can also build the preview by hand:

```ts
onGenerateDragPreview = ({ nativeSetDragImage }: ElementEventPayloadMap['onGenerateDragPreview']) => {
  setCustomNativeDragPreview({
    nativeSetDragImage,
    render({ container }) {
      const preview = document.createElement('div');
      preview.textContent = 'My preview';
      Object.assign(preview.style, { padding: '20px', backgroundColor: 'lightpink' });
      container.appendChild(preview);
    },
  });
};
```

#### Positioning the drag preview

`getOffset()` controls where the preview sits relative to the pointer. It returns `{ x, y }`, the
point of the `container` that will be under the pointer:

| Returned offset (`rect = container.getBoundingClientRect()`) | Under the pointer |
|---|---|
| `{ x: 0, y: 0 }` **(default)** | top left of `container` |
| `{ x: rect.width, y: 0 }` | top right |
| `{ x: rect.width, y: rect.height }` | bottom right |
| `{ x: 0, y: rect.height }` | bottom left |

```ts
type GetOffsetFn = (args: { container: HTMLElement }) => { x: number; y: number };
```

- `x` and `y` must be numbers (a platform requirement).
- Negative values are not supported by browsers. To push the preview away from the pointer, use
  `pointerOutsideOfPreview` (below).
- Values are capped at the `border-box`: `{ x: rect.width + 1, y: rect.height + 1 }` becomes
  `{ x: rect.width, y: rect.height }`.
- `getOffset` is called in the next microtask after `render`, so a framework (including Ember's
  `in-element` render) has finished rendering into the `container` by then.

```ts
setCustomNativeDragPreview({
  nativeSetDragImage,
  // place the (near) top middle of the container under the pointer
  getOffset: ({ container }) => {
    const rect = container.getBoundingClientRect();
    return { x: rect.width / 2, y: 16 };
  },
  render: ({ container }) => { /* ... */ },
});
```

There are three `getOffset` helpers:

**`centerUnderPointer`** centers the preview under the pointer.

```ts
import { centerUnderPointer } from '@atlaskit/pragmatic-drag-and-drop/utils/center-under-pointer';

setCustomNativeDragPreview({ nativeSetDragImage, getOffset: centerUnderPointer, render });
```

**`pointerOutsideOfPreview`** pushes the preview in front of the pointer, in every browser. `x` and
`y` can be any CSS value.

```ts
import { pointerOutsideOfPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/pointer-outside-of-preview';

setCustomNativeDragPreview({
  nativeSetDragImage,
  getOffset: pointerOutsideOfPreview({ x: '8px', y: 'calc(var(--grid) * 2)' }),
  render,
});
```

- In left-to-right languages the preview is pushed to the right of the pointer; in right-to-left
  languages, to the left. The direction is read from `dir` on the `container` (inherited from
  `body`); set `container.dir = 'ltr'` in `render` to force it.
- CSS variables used in the offset must be available on `<body>`, since `container` is a child of
  `<body>`.
- On iOS, iPadOS and Android the preview is centered under the pointer: those platforms always
  center native previews during a drag.

**`preserveOffsetOnSource`** keeps the pointer at the same spot on the preview as it was on the
draggable, for a seamless lift. It works best when the preview has the same size as the draggable.

```ts
import { preserveOffsetOnSource } from '@atlaskit/pragmatic-drag-and-drop/utils/preserve-offset-on-source';

onGenerateDragPreview = ({ nativeSetDragImage, location, source }: ElementEventPayloadMap['onGenerateDragPreview']) => {
  setCustomNativeDragPreview({
    nativeSetDragImage,
    getOffset: preserveOffsetOnSource({ element: source.element, input: location.current.input }),
    render: ({ container }) => { /* ... */ },
  });
};
```

On Android the preview is always centered under the pointer. On iOS and iPadOS it starts matching
the source, then slides to center under the pointer during the drag (platform behavior).

#### Gotcha: CSS transforms

Support for CSS transforms on a custom native preview is mixed:

| | Scale | Rotate | Translate (avoid) |
|---|---|---|---|
| Chrome (114) | works | works | works |
| Firefox (115) | works | works | works |
| Safari (16.5.2) | broken | broken | broken |

Don't use `translate` to position a preview or push it away from the pointer: use `getOffset`. Use
transforms only as a progressive enhancement, outside Safari:

```ts
const isSafari = navigator.userAgent.includes('AppleWebKit') && !navigator.userAgent.includes('Chrome');
```

### Approach 2: change the appearance of the draggable

::: info
This approach performs best but has more gotchas. Most apps should use `setCustomNativeDragPreview`.
:::

If you do nothing, the browser takes a picture of the draggable element itself. Event timing lets
you control what that picture looks like:

1. In `onGenerateDragPreview`, make the visual changes you want in the preview.
2. In `onDragStart`, revert them (the user never sees them, because of paint timing), and apply the
   styles that show which element is being dragged.
3. In `onDrop`, remove the styles applied during the drag.

`DraggableState` follows exactly these phases (`status` is `preview`, then `dragging`, then `idle`),
so a class binding does it:

```gts
<template>
  <div
    class="card {{this.drag.status}}"
    {{draggable state=this.drag}}
  >{{@title}}</div>
</template>
```

```css
.card.preview { background: white; } /* captured in the drag image */
.card.dragging { opacity: 0.4; }     /* what stays behind during the drag */
```

Browser constraints for this technique:

- The draggable must be _completely_ visible at the start of the drag: not cut off by scroll (see
  [`scrollJustEnoughIntoView`](#scrolljustenoughintoview)) or covered by layers such as popups.
- The pointer must still be over the draggable after your `onGenerateDragPreview` changes, so don't
  change its size.
- Avoid CSS `transform` on the draggable. In Safari, transforms that affect a draggable can break
  native previews, both when applied
  [before a drag starts](https://bugs.webkit.org/show_bug.cgi?id=246734) and when applied in
  `onGenerateDragPreview`.

## Non-native custom drag previews

You can also disable the native preview and render your own. You can then update the preview during
the drag, but it is slower, and it cannot leave the browser window.

1. Disable the native preview:

   ```ts
   import { disableNativeDragPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/disable-native-drag-preview';

   onGenerateDragPreview = ({ nativeSetDragImage }: ElementEventPayloadMap['onGenerateDragPreview']) => {
     disableNativeDragPreview({ nativeSetDragImage });
   };
   ```

   This uses a transparent 1x1 image as the native preview, which gave the best results across
   browsers and devices.

2. Render your element in `onDragStart`, under the pointer (`location.initial.input`), ideally with
   `in-element` into a layer at the top of the page.
3. Move it in `onDrag` (`location.current.input`).
4. Remove it in `onDrop`.

You will likely want [`preventUnhandled`](../utilities#preventunhandled) too. Without it, when the
user drops outside any drop target, the browser plays its "return home" animation: invisible, since
the native preview is hidden, but the user still waits for it before the drop completes.

## No drag preview

Some experiences, such as resizing, need no preview at all: just disable the native drag preview as
above.

```gts
import { draggable } from 'ember-pragmatic-dnd';
import { disableNativeDragPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/disable-native-drag-preview';

const noPreview = ({ nativeSetDragImage }: { nativeSetDragImage: DataTransfer['setDragImage'] | null }) =>
  disableNativeDragPreview({ nativeSetDragImage });

<template>
  <div class="resize-handle" {{draggable onGenerateDragPreview=noPreview}}></div>
</template>
```

## `scrollJustEnoughIntoView`

If a draggable is partly scrolled out of view, the default native preview is cut off.
`scrollJustEnoughIntoView` scrolls it just enough into view before the browser takes its picture;
useful when you don't use `setCustomNativeDragPreview`.

```gts
import { draggable, type ElementEventPayloadMap } from 'ember-pragmatic-dnd';
import { scrollJustEnoughIntoView } from '@atlaskit/pragmatic-drag-and-drop/utils/scroll-just-enough-into-view';

const onGenerateDragPreview = ({ source }: ElementEventPayloadMap['onGenerateDragPreview']) =>
  scrollJustEnoughIntoView({ element: source.element });

<template>
  <div {{draggable onGenerateDragPreview=onGenerateDragPreview}}>Drag me</div>
</template>
```

Drag a card that is partly hidden by the container's scroll: it is scrolled into full view first.

<EmberDemo name="core/scroll-just-enough-into-view" />

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package/adapters/element/drag-previews) (Apache-2.0).
