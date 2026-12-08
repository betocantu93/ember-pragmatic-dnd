---
title: Auto scroll
description: Automatic scrolling of scroll containers and the window during a drag, with the autoScrollFor* modifiers, window registrations and unsafe overflow scrolling.
---

# Auto scroll

`@atlaskit/pragmatic-drag-and-drop-auto-scroll` scrolls scroll containers and the window while the
user drags near their edges, much more pleasantly than the browser's built-in auto scroll. It works
with any arrangement of scrollable elements, and you can change that arrangement in any way during a
drag. It has no dependency on a view library.

```bash
pnpm add @atlaskit/pragmatic-drag-and-drop-auto-scroll
```

`ember-pragmatic-dnd` wraps its element registrations in modifiers (they need the element's lifetime
and live args, like drop targets), and its window registrations in owner-bound functions:

| Upstream | Ember | Import from |
|---|---|---|
| `autoScrollForElements({ element, ...args })` | `{{autoScrollForElements ...args}}` | `ember-pragmatic-dnd/auto-scroll/element` |
| `autoScrollWindowForElements(args)` | `autoScrollWindowForElements(this, args)` | `ember-pragmatic-dnd/auto-scroll/element` |
| `autoScrollForExternal`, `autoScrollWindowForExternal` | same, modifier and function | `ember-pragmatic-dnd/auto-scroll/external` |
| `autoScrollForTextSelection`, `autoScrollWindowForTextSelection` | same, modifier and function | `ember-pragmatic-dnd/auto-scroll/text-selection` |
| `unsafeOverflowAutoScrollFor{Elements,External,TextSelection}` | modifiers | `ember-pragmatic-dnd/auto-scroll/unsafe-overflow/{element,external,text-selection}` |

Drag a card near the edge of a column, or of the board:

<EmberDemo name="auto-scroll/over-element" />

## Auto scrolling scrollable elements

An element registered for auto scrolling scrolls as the user drags close to its edges. Each kind of
drag has its own auto scroller:

```gts
import { dropTargetForElements } from 'ember-pragmatic-dnd';
import { autoScrollForElements } from 'ember-pragmatic-dnd/auto-scroll/element';

// a scroll container doesn't need to be a drop target, but this one is
<template>
  <div
    class="list"
    style="overflow-y: scroll;"
    {{dropTargetForElements}}
    {{autoScrollForElements}}
  >
    {{yield}}
  </div>
</template>
```

Auto scrolling starts when the element is inserted and stops when it is removed.

### Rules and behavior

- Position and style your scrollable elements however you like, and nest them as deeply as you like.
- Only registered elements get this auto scrolling; others keep the browser's default.
- A registered element does not need to be a drop target.
- Registrations are per kind of drag: `{{autoScrollForElements}}` for elements,
  `{{autoScrollForExternal}}` for external drags.
- During a drag you can register and unregister elements, and change their styles, layout or size.

## Element arguments

The modifiers take upstream's options without `element` (the element the modifier is on, and the
unique key of the registration). Args are read live: a new function takes effect without
re-registering.

- `canScroll: (args) => boolean`: whether to auto scroll. It does _not_ stop the browser's built-in
  auto scrolling (which cannot be turned off) or manual scrolling during a drag; it turns off this
  package's auto scrolling, which is much easier to trigger. Handy to only scroll for some kinds of
  entity:

  ```gts
  <template>
    <div {{autoScrollForElements canScroll=this.isCard}}></div>
  </template>
  ```

  ```ts
  // only auto scroll while a card is dragged
  isCard = ({ source }: ElementGetFeedbackArgs) => source.data.type === 'card';

  type ElementGetFeedbackArgs = {
    /** The user's current input */
    input: Input;
    /** What is being dragged */
    source: DragType['payload'];
    /** The element trying to be scrolled */
    element: Element;
  };
  ```

- `getAllowedAxis: (args) => 'vertical' | 'horizontal' | 'all'`: only auto scroll on one axis
  ([axis locking](#axis-locking)).
- `getConfiguration: (args) => { maxScrollSpeed: 'standard' | 'fast' }`: the configuration is
  deliberately small, to keep experiences consistent. Use the default `"standard"` speed for most
  experiences; on some larger ones `"fast"` can feel better.

  ```gts
  const fast = () => ({ maxScrollSpeed: 'fast' as const });

  <template>
    <div {{autoScrollForElements getConfiguration=fast}}></div>
  </template>
  ```

## Auto scrolling the window

```ts
import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import { autoScrollWindowForElements } from 'ember-pragmatic-dnd/auto-scroll/element';

export default class Board extends Component {
  constructor(owner: Owner, args: object) {
    super(owner, args);
    // window auto scrolling while this board is rendered
    autoScrollWindowForElements(this);
  }
}
```

`autoScrollWindowForExternal(this)` and `autoScrollWindowForTextSelection(this)` do the same for the
other kinds of drag. The registration is removed when `this` is destroyed. These functions return
nothing; upstream copies window args at registration, so pass a plain object whose callbacks read
`this`.

### Rules and behavior

- Register window auto scrolling to enable it; otherwise only the browser's built-in auto scrolling
  happens.
- Registrations are per kind of drag: `autoScrollWindowForElements` scrolls while an element is
  dragged, `autoScrollWindowForExternal` while something from outside the window is dragged over it.
- Several registrations can coexist; one is enough for the window to scroll.
- During a drag you can register or unregister window auto scrolling, and the document can grow or
  shrink.

### Window arguments

- `canScroll: (args) => boolean`, with `args` being `{ input, source }`: as for elements.

  ```ts
  autoScrollWindowForElements(this, {
    // only auto scroll while a card is dragged
    canScroll: ({ source }) => source.data.type === 'card',
  });
  ```

- `getAllowedAxis` and `getConfiguration`, as for elements.

## Scroll speed dampening

The scroll speed is slowed down by two factors: the time spent over an element, and the distance to
its edge.

### Time dampening

The longer the user drags over a scrollable entity, the faster it scrolls (up to a limit). This
avoids losing context by scrolling too fast when lifting a draggable inside a scroll container, or
when dragging into one. It is tuned to balance not losing context with getting things done quickly,
and is shared between "over element" and [overflow](#unsafe-overflow-scrolling) scrolling.

Time dampening is reset when:

- a scrollable entity is unregistered for more than one frame
- a scrollable entity is no longer dragged over (except the window, see below)
- the drag finishes

The window's timer is not reset when the user leaves the window: Pragmatic drag and drop publishes
no "leave window" or "enter window" events.

### Distance dampening

The closer the pointer is to the edge of a scrollable entity, the faster it scrolls, so the user
controls the speed by moving closer or further. The maximum speed is reached a short distance before
the actual edge: the user does not have to be right on the edge to get it.

## Dynamic scroll speed

The scroll change per frame adapts to the device's frame rate:

- **60fps**: up to the maximum target scroll change per frame.
- **Faster (such as 120fps displays)**: a smaller change per frame, so the visible speed matches a
  60fps device instead of scrolling twice as fast.
- **Slower than 60fps**: the change per frame is capped at the 60fps value rather than raised.
  Bigger jumps would feel janky; the overall speed is lower, but scrolling stays smooth.

These rules apply per frame, so one device can move between all three in the same drag.

## Scroll bubbling

To match the browser and feel right:

- Only scroll the scrollable entities the pointer is currently over.
- Scroll the innermost one first, then work upwards (_bubble ordering_, the same order as Pragmatic
  drag and drop's events).
- Scroll only one entity per axis (vertical, horizontal) per frame. To be scrolled on an axis, an
  entity needs available scroll in that direction.

With a scrollable `child` inside a scrollable `parent`, both could be scrolled forwards on both axes
based on hitboxes:

- If both have available scroll on both axes, `child` is scrolled on both axes and `parent` is not
  scrolled.
- If `child` has no vertical scroll left but horizontal scroll, `child` scrolls horizontally and
  `parent` vertically.

## Deferred loading

The package can be loaded asynchronously, even after a drag has started:

```ts
const { autoScrollForElements } = await import('ember-pragmatic-dnd/auto-scroll/element');
```

## Axis locking

```gts
const vertical = () => 'vertical' as const;

<template>
  <div {{autoScrollForElements getAllowedAxis=vertical}}></div>
</template>
```

Browsers have a built-in auto scroller during drags that cannot be turned off, and users can scroll
any container manually during a drag. This package complements them, so it cannot lock an axis on
its own: `getAllowedAxis` only restricts _this package's_ scrolling, and the browser keeps scrolling
every scrollable axis. To fully lock an axis, make the container scroll in one direction only
(`overflow-x: hidden` or `overflow-y: hidden`).

Changing the allowed axis mid-drag does not reset time dampening (changing what `canScroll` returns
does): the auto scroller continues at its current speed on the newly allowed axis.

## Declarative registration

The package scrolls only what you register, rather than everything scrollable. Registrations:

- allow per-element configuration (speed, hitboxes)
- make it easy to enable and disable scrolling during a drag (`canScroll`)
- match the rest of Pragmatic drag and drop's declarative API
- are cheap: finding scrollable elements automatically would mean calling
  `window.getComputedStyle()` on every element, which performs poorly

## Unsafe overflow scrolling

Overflow scrolling keeps scrolling an element when the user is no longer over it, for example above
or below a column. In this demo the board and columns only use overflow scrolling:

<EmberDemo name="auto-scroll/unsafe-overflow-only" />

::: warning Avoid overflow scrolling
It is called unsafe because of these challenges. Only use it with a strong justification.
:::

- **It can confuse users.** The drop target only changes when the user drags over an element, so
  the interface can scroll while the drop target stays the same, because the user is not over it.
- **It is easy to make strange experiences.** Several elements can scroll at once in unexpected ways:
  the DOM hierarchy no longer guarantees a sensible order. You control the setup, so make sure it
  works well for your experience.
- **It is more expensive.** Over-element scrolling finds scroll containers through the DOM
  hierarchy. Overflow scrolling cannot: every registration calls `getBoundingClientRect()` each
  animation frame to re-create hit testing. Don't add many.

### Registering overflow scrolling

Overflow scrolling only scrolls when the user is _outside_ the element. To also scroll while over
it, add over-element auto scrolling too:

```gts
import { dropTargetForElements } from 'ember-pragmatic-dnd';
import { autoScrollForElements } from 'ember-pragmatic-dnd/auto-scroll/element';
import { unsafeOverflowAutoScrollForElements } from 'ember-pragmatic-dnd/auto-scroll/unsafe-overflow/element';

// autoScrollForElements scrolls while over the element,
// unsafeOverflowAutoScrollForElements while outside it:
// up to 400px above and below the element
const getOverflow = () => ({
  forTopEdge: { top: 400 },
  forBottomEdge: { bottom: 400 },
});

<template>
  <div
    style="overflow-y: scroll;"
    {{dropTargetForElements}}
    {{autoScrollForElements}}
    {{unsafeOverflowAutoScrollForElements getOverflow=getOverflow}}
  >
    {{yield}}
  </div>
</template>
```

The rules are as flexible as for over-element scrolling: any setup, and anything can change during
a drag.

### Arguments

- `getOverflow: () => ProvidedHitboxSpacing` (required): how far beyond each edge overflow
  scrolling reaches. For each edge, the main-axis distance (such as `top` for the top edge) and,
  optionally, the cross-axis distances (such as `left` and `right` for the top edge). The inward part
  of each edge's hitbox is the same as for over-element scrolling.

  ```ts
  const getOverflow = () => ({
    forTopEdge: {
      // scroll up while up to 2000px above the element
      top: 2000,
      // ...and up to 200px to its left or right
      left: 200,
      right: 200,
    },
  });
  ```

- `canScroll`, `getAllowedAxis`, `getConfiguration`: as for over-element scrolling.

### Scroll speed

- It builds on over-element scrolling, and shares its time dampening, so speed carries over when
  moving between over-element and overflow scrolling.
- Outside the element on an edge's main axis (above the top edge, for example), the maximum speed
  applies.
- Distance dampening applies in the cross-axis part of an edge's hitbox (beside the element), so the
  speed within an edge is the same inside and outside the element.

### Window scrolling

Overflow scrolling does not apply to the window: browsers stop sending events to the document once
the user has left the window. Use [window auto scrolling](#auto-scrolling-the-window).

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/optional-packages/auto-scroll/about) (Apache-2.0).
