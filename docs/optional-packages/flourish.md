---
title: Flourish
description: Small visual effects for drag and drop, such as flashing an element after it moved, used directly from the flourish package.
---

# Flourish

`@atlaskit/pragmatic-drag-and-drop-flourish` adds small visual flourishes to drag and drop
experiences. It is one function on an element, so Ember uses it directly.

```bash
pnpm add @atlaskit/pragmatic-drag-and-drop-flourish
```

## Post-move flash

`triggerPostMoveFlash(element)` makes an element flash. Use it on an item once it has finished
moving, to make clear where it landed.

| Argument | Type | |
|---|---|---|
| `element` (required) | `HTMLElement` | the element that has just moved |

It uses Atlassian Design System motion durations and color tokens (`@atlaskit/motion`,
`@atlaskit/tokens`). It is simple to reimplement with your own styles if you prefer.

<EmberDemo name="flourish/basic" />

```gts
import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { modifier } from 'ember-modifier';
import { triggerPostMoveFlash } from '@atlaskit/pragmatic-drag-and-drop-flourish/trigger-post-move-flash';

export default class Card extends Component {
  element: HTMLElement | null = null;

  setElement = modifier((element: HTMLElement) => {
    this.element = element;
  });

  flash = () => {
    if (this.element) triggerPostMoveFlash(this.element);
  };

  <template>
    <div class="card" {{this.setElement}}>{{yield}}</div>
    <button type="button" {{on "click" this.flash}}>Run animation</button>
  </template>
}
```

After a drop, the moved item is usually re-rendered in its new place, so flash it once Ember has
rendered: for example from the list, after updating your data, find the item's element (a registry
of elements by id, filled by a modifier, works well) and flash it in `schedule('afterRender', ...)`.
The [List example](../examples/list) does this.

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/optional-packages/flourish/about) (Apache-2.0).
