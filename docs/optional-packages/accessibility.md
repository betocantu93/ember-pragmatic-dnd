---
title: Accessibility
description: DragHandleButton, a native button styled as a drag handle, ported to Glimmer from Pragmatic drag and drop's React accessibility package.
---

# Accessibility

Upstream's `@atlaskit/pragmatic-drag-and-drop-react-accessibility` holds React components that help
set up accessible experiences. `ember-pragmatic-dnd` ports them to Glimmer components with the same
names, arguments and look, and no React or Emotion:

| Upstream (React) | Ember |
|---|---|
| `DragHandleButton` from `.../react-accessibility/drag-handle-button` | `DragHandleButton` from `ember-pragmatic-dnd/accessibility/drag-handle-button` |
| `DragHandleButtonSmall` from `.../drag-handle-button-small` (deprecated) | `DragHandleButtonSmall` from `ember-pragmatic-dnd/accessibility/drag-handle-button-small` (deprecated) |

See the [accessibility guidelines](../accessibility-guidelines) for how to use them.

## Drag handle button

A button styled to look like a drag handle.

::: warning
It does not use `@atlaskit/button`, which cancels `mousedown` events and so prevents dragging: it
renders a native `<button>`.
:::

```gts
import { DragHandleButton } from 'ember-pragmatic-dnd/accessibility/drag-handle-button';

<template>
  <DragHandleButton @label="Reorder Clean dishes" />
</template>
```

### Arguments

| Argument | Type | |
|---|---|---|
| `@label` (required) | `string` | describes the button in context, as its accessible name (for example "Reorder Clean dishes") |
| `@appearance` | `'default' \| 'subtle' \| 'selected'` | base styling. Defaults to `default` |
| `@isSelected` | `boolean` | styles the button as selected |
| `@testId` | `string` | rendered as `data-testid`, a hook for automated tests |
| `@type` | `'button' \| 'submit' \| 'reset'` | the button's `type`. Defaults to `button` |

Upstream forwards a `ref` and spreads other button props onto the `<button>`. In Ember, attributes
and modifiers go straight on the component and land on the `<button>`: `{{draggable}}`,
`{{on "click"}}`, a menu trigger modifier, `aria-*` attributes.

Its `:hover`, `:active` and `:focus-visible` styles are a small stylesheet that the component adds
to `<head>` the first time it renders; there is nothing to import. Colors are Atlassian design tokens
with the default light theme's values as fallbacks. In Safari, which does not focus buttons on click,
the button gets `tabindex="0"` so a click focuses it as in other browsers.

### Making it the draggable

Put `{{draggable}}` on the handle itself, and use a [custom drag preview](../core-package/adapters/drag-previews)
to show the whole item while dragging:

```gts
import Component from '@glimmer/component';
import { draggable, DraggableState } from 'ember-pragmatic-dnd';
import { DragHandleButton } from 'ember-pragmatic-dnd/accessibility/drag-handle-button';

export default class Task extends Component<{ Args: { task: { id: string; title: string } } }> {
  drag = new DraggableState();
  getInitialData = () => ({ taskId: this.args.task.id });

  <template>
    <div class="task {{if this.drag.isDragging 'dragging'}}">
      <DragHandleButton
        @label="Reorder {{@task.title}}"
        {{draggable getInitialData=this.getInitialData state=this.drag}}
      />
      {{@task.title}}
    </div>
  </template>
}
```

Or keep the whole item draggable and pass the button as the `dragHandle`:

```gts
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { modifier } from 'ember-modifier';
import { draggable } from 'ember-pragmatic-dnd';
import { DragHandleButton } from 'ember-pragmatic-dnd/accessibility/drag-handle-button';

export default class Task extends Component {
  @tracked handle: HTMLElement | null = null;
  setHandle = modifier((element: HTMLElement) => {
    this.handle = element;
  });

  <template>
    <div class="task" {{draggable dragHandle=this.handle}}>
      <DragHandleButton @label="Reorder {{@task.title}}" {{this.setHandle}} />
      {{@task.title}}
    </div>
  </template>
}
```

### Dropdown menu

The drag handle can also be the trigger of a menu with the movement actions, the accessible
alternative to dragging. Upstream merges the menu's `triggerRef` with its own ref; in Ember, put the
menu's trigger modifier and `{{draggable}}` on the button together.

<EmberDemo name="react-accessibility/drag-handle-dropdown-menu" />

```gts
<template>
  <MyDropdownMenu as |menu|>
    <DragHandleButton
      @label="Reorder {{@item.label}}"
      {{menu.trigger}}
      {{draggable getInitialData=this.getInitialData}}
    />
    <menu.Items>
      <menu.Item @onSelect={{this.moveUp}}>Move up</menu.Item>
      <menu.Item @onSelect={{this.moveDown}}>Move down</menu.Item>
    </menu.Items>
  </MyDropdownMenu>
</template>
```

`MyDropdownMenu` stands for your app's menu component. The [List example](../examples/list) is a
full version of this pattern.

## Small variant (deprecated)

::: warning Deprecated
`DragHandleButtonSmall` uses a tiny icon (below the 12px x 12px minimum of Atlassian's icon system,
and hard to see), and its 8px x 16px target is below the 24px x 24px
[minimum target size](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html). Use
`DragHandleButton`.
:::

It is meant for experiences with very little room for a drag handle, and takes the same arguments:

```gts
import { DragHandleButtonSmall } from 'ember-pragmatic-dnd/accessibility/drag-handle-button-small';

<template>
  <DragHandleButtonSmall @label="Reorder" />
</template>
```

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/optional-packages/react-accessibility/about) (Apache-2.0).
