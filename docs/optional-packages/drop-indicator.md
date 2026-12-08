---
title: Drop indicator
description: Glimmer components that show where a drop will land (lines, borders, group highlights), ported from Pragmatic drag and drop's React drop indicator package.
---

# Drop indicator

Drop indicators show what the user will achieve when they drop, usually by drawing the information
from the [hitbox package](./hitbox): a line on the closest edge, a border to combine, and so on.
They follow Atlassian's design guidelines for drag and drop.

Upstream's `@atlaskit/pragmatic-drag-and-drop-react-drop-indicator` is React only. `ember-pragmatic-dnd`
ports it to Glimmer components with the same names, arguments and visuals:

| Upstream (React) | Ember |
|---|---|
| `DropIndicator` from `.../react-drop-indicator/box` | `DropIndicator` from `ember-pragmatic-dnd/drop-indicator/box` |
| `DropIndicator` from `.../border` | `DropIndicator` from `ember-pragmatic-dnd/drop-indicator/border` |
| `DropIndicator` from `.../list-item` | `DropIndicator` from `ember-pragmatic-dnd/drop-indicator/list-item` |
| `DropIndicator` from `.../tree-item` | `DropIndicator` from `ember-pragmatic-dnd/drop-indicator/tree-item` |
| `GroupDropIndicator` from `.../group` | `GroupDropIndicator` from `ember-pragmatic-dnd/drop-indicator/group` |
| type `Colors` from `.../types` | type `Colors` from `ember-pragmatic-dnd/drop-indicator/types` |

Props become arguments (`edge` → `@edge`). The components use inline styles, so there is no
stylesheet to import. Colors are Atlassian design tokens (`var(--ds-*)`) with the default light
theme's values as fallbacks: apps with Atlassian themes get their theme, other apps get upstream's
look. The `list-item` and `tree-item` indicators take hitbox instructions, so they need
`@atlaskit/pragmatic-drag-and-drop-hitbox`; `box`, `border` and `group` don't.

You can also draw your own indicators from hitbox information.

## Colors

Every indicator takes an optional `@colors`, which selects the token roles without changing
position, size or behavior:

| `@colors` | Default stroke | Warning stroke | Active group background |
|---|---|---|---|
| `"standard"` (default) | `color.border.selected` | `color.border.warning` | `color.background.information` |
| `"dedicated"` | `color.border.dropindicator` | `color.border.dropindicator.warning` | `color.background.droptarget` |

`@appearance` and blocked instructions still choose between default and warning feedback within the
chosen scheme.

```gts
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
import type { Colors } from 'ember-pragmatic-dnd/drop-indicator/types';

const colors: Colors = 'dedicated';

<template>
  <DropIndicator @edge="bottom" @colors={{colors}} />
</template>
```

Choose the scheme in your app. Before using `"dedicated"`, make sure your theme defines the
dedicated drag and drop tokens; custom themes that override the standard roles must also override
the drag and drop ones to keep their colors.

<EmberDemo name="react-drop-indicator/colors" />

## `position: relative`

All drop indicators except the [group](#group) one use `position: absolute`, so they are placed
relative to the closest parent with `position: relative` (or another
[non-static position](https://developer.mozilla.org/en-US/docs/Web/CSS/position)). Render them inside
the drop target:

```gts
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/list-item';

<template>
  <div style="position: relative; padding: 8px;">
    <span>{{@content}}</span>
    {{#if @instruction}}
      <DropIndicator @instruction={{@instruction}} />
    {{/if}}
  </div>
</template>
```

## List item

::: info
Needs a [`position: relative` parent](#position-relative).
:::

Draws a [list item hitbox](./hitbox#list-item) instruction: a [box](#box) line for
`"reorder-before"` and `"reorder-after"`, a [border](#border) for `"combine"`, in the warning color
when the instruction is blocked.

```ts
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/list-item';
```

| Argument | |
|---|---|
| `@instruction` | the `Instruction` to draw ([hitbox](./hitbox#list-item)) |
| `@lineGap` | the gap between list items (see [gap](#gap)) |
| `@lineType` | the line variant (see [type](#type)) |
| `@colors` | token roles (see [colors](#colors)) |

### Vertical list

<EmberDemo name="react-drop-indicator/list-item-vertical" />

### Horizontal list

<EmberDemo name="react-drop-indicator/list-item-horizontal" />

## Box

::: info
Needs a [`position: relative` parent](#position-relative).
:::

Draws a line on an `Edge` (`top`, `right`, `bottom`, `left`), usually the
[closest edge](./hitbox#closest-edge).

```ts
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
```

| Argument | |
|---|---|
| `@edge` (required) | `'top' \| 'right' \| 'bottom' \| 'left'` |
| `@gap` | a CSS size: the distance between your drop targets (see [gap](#gap)) |
| `@appearance` | `'default' \| 'warning'` |
| `@type` | `'terminal' \| 'terminal-no-bleed' \| 'no-terminal'` |
| `@indent` | a CSS size: extra indentation on the line's main axis |
| `@colors` | token roles (see [colors](#colors)) |

If the element you position against has a `border`, wrap it in another element with
`position: relative` for `@gap` to be right:

```gts
<template>
  <div style="position: relative;">
    <div class="item-with-border">
      <span>{{@content}}</span>
      {{#if @closestEdge}}
        <DropIndicator @edge={{@closestEdge}} />
      {{/if}}
    </div>
  </div>
</template>
```

### Edge

<EmberDemo name="react-drop-indicator/box-edge" />

`@edge` is required, so that you only render the indicator when it is needed (fewer components and
DOM nodes). With [`DropTargetState`](../core-package/tracked-state) and the
[closest edge hitbox](./hitbox#closest-edge):

```gts
import Component from '@glimmer/component';
import { draggable, dropTargetForElements, DropTargetState } from 'ember-pragmatic-dnd';
import { attachClosestEdge, extractClosestEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge';
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';

export default class Item extends Component {
  drop = new DropTargetState();

  getData = ({ input, element }) =>
    attachClosestEdge({}, { input, element, allowedEdges: ['top', 'bottom'] });

  get closestEdge() {
    return this.drop.data ? extractClosestEdge(this.drop.data) : null;
  }

  <template>
    <div style="position: relative;" {{draggable}} {{dropTargetForElements getData=this.getData state=this.drop}}>
      <div class="item">item A</div>
      {{! only rendered while needed }}
      {{#if this.closestEdge}}
        <DropIndicator @edge={{this.closestEdge}} />
      {{/if}}
    </div>
  </template>
}
```

### Type

- `"terminal"` (default): a terminal (a circle with a hole in it) at the start of the line; half of it
  bleeds out of the containing element. First preference for Atlassian experiences.
- `"terminal-no-bleed"`: the terminal stays inside the containing element, for when it cannot bleed
  out (for example inside a scroll container without padding). Second preference.
- `"no-terminal"`: a full width line with no terminal. Third preference.

<EmberDemo name="react-drop-indicator/box-type" />

### Appearance

`@appearance` is `"default"` or `"warning"`. The [color scheme](#colors) decides which tokens
provide those colors.

<EmberDemo name="react-drop-indicator/box-appearance" />

### Gap

Drop targets are often separated by a gap (as in a list). Pass that gap as `@gap` and the indicator
is drawn in the middle of it.

::: tip
To keep showing an indicator while the user is _between_ drop targets, make your drop targets
[sticky](../core-package/drop-targets#getissticky).
:::

<EmberDemo name="react-drop-indicator/box-gap" />

With `@gap`, the indicator stays in the same place when the user moves from the bottom edge of one
drop target to the top edge of the next:

<EmberDemo name="react-drop-indicator/box-overlap" />

### Indent

Some experiences need an indented indicator, such as a tree where the line shifts with the item's
level.

<EmberDemo name="react-drop-indicator/box-indent" />

## Border

::: info
Needs a [`position: relative` parent](#position-relative).
:::

Draws a border around an element. It is drawn with `position: absolute` rather than a real border,
to support tree item indentation, so like the other indicators it is placed relative to the closest
`position: relative` parent.

```ts
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/border';
```

| Argument | |
|---|---|
| `@appearance` | `'default' \| 'warning'` |
| `@colors` | token roles (see [colors](#colors)) |
| `@indent` | a CSS size to indent the border (used by tree items) |

<EmberDemo name="react-drop-indicator/border-showcase" />

## Group

Shows that the user is over a group of items. It offers little control for now; `@colors` selects
its [color scheme](#colors). Unlike the other indicators:

- it does not need a `position: relative` parent: it wraps the group's elements (pass them as its
  block)
- it is always rendered, and `@isActive` toggles it
- it is often useful to make it a drop target. Upstream forwards a `ref` for that; in Ember, put the
  modifier straight on the component (`...attributes` lands on its `<div>`)

| Argument | |
|---|---|
| `@isActive` (required) | whether the group is highlighted |
| `@colors` | token roles (see [colors](#colors)) |
| `@testId` | rendered as `data-testid` |

<EmberDemo name="react-drop-indicator/group-list" />

```gts
import Component from '@glimmer/component';
import { dropTargetForElements, DropTargetState } from 'ember-pragmatic-dnd';
import { GroupDropIndicator } from 'ember-pragmatic-dnd/drop-indicator/group';

const canDrop = ({ source }) => source.data.type === 'menu-item';
const getData = () => ({ type: 'menu-item-group' });

export default class MenuItemGroup extends Component {
  drop = new DropTargetState();

  <template>
    <GroupDropIndicator
      @isActive={{this.drop.isInnermost}}
      {{dropTargetForElements canDrop=canDrop getData=getData state=this.drop}}
    >
      {{yield}}
    </GroupDropIndicator>
  </template>
}
```

`DropTargetState.isInnermost` is `true` when this group is the innermost drop target under the
user. If items inside the group are drop targets too, filter for the innermost _group_ instead, from
`location.current.dropTargets` in `onDragStart` / `onDropTargetChange`:

```ts
@tracked isInnermostGroup = false;

update = ({ location, self }: ElementDropTargetEventBasePayload) => {
  const [innermost] = location.current.dropTargets.filter((t) => t.data.type === 'menu-item-group');
  this.isInnermostGroup = innermost?.element === self.element;
};
clear = () => (this.isInnermostGroup = false);
// {{dropTargetForElements onDragStart=this.update onDropTargetChange=this.update onDrop=this.clear}}
```

## Tree item

::: warning
Prefer the [list item](#list-item) indicator with the list item hitbox, which can also power trees.
:::

::: info
Needs a [`position: relative` parent](#position-relative).
:::

Draws a [tree item hitbox](./hitbox#tree-item) instruction (`@instruction`, `@colors`):

- a line for reordering (`"reorder-above"`, `"reorder-below"`), indented to the item's level, and
  for `"reparent"`, indented to the desired level
- a border for `"make-child"`
- the warning color for blocked instructions, deliberately, so the user can see that the
  instruction is blocked

```ts
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/tree-item';
```

<EmberDemo name="react-drop-indicator/tree-item" />

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/optional-packages/react-drop-indicator/about) (Apache-2.0).
