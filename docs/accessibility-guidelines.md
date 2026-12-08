---
title: Accessibility guidelines
description: Provide accessible alternatives to pointer-based drag and drop - let people trigger the same outcomes, tell them what happened, and keep their focus.
---

# Accessibility guidelines

Every person should be able to achieve the same outcomes in your interface, whatever technology they
use.

The [core package](./core-package/) does not add accessible controls automatically: no single
pattern works for every situation. Use these guidelines, the
[optional packages](./optional-packages/) (the [drag handle button](./optional-packages/accessibility)
and the [live region](./optional-packages/live-region)), and your own components to build accessible
experiences. Upstream's guidelines mention Atlassian Design System components (such as its inline
menu); use your app's equivalents, or implement accessibility another way if you prefer.

## Always provide alternatives to dragging

Not everyone can complete a pointer-based drag. Give people using assistive technologies other ways
to achieve the same outcomes. An alternative flow must:

1. let the user trigger an outcome
2. tell the user what they achieved
3. let the user easily continue with more outcomes

## 1. Let the user trigger an outcome

Use visible, accessible controls (buttons, menus, forms) so people using assistive technologies can
trigger the same outcomes as a drag.

### General pattern: buttons and menus

A draggable entity should have a button that opens a menu of outcomes:

- Movement outcomes can go in the entity's **More (...)** button menu.
- A **More (...)** button does not replace the drag handle icon.
- If the entity has no **More (...)** button and moving is its only possible action, turn the drag
  handle icon into a [drag handle menu button](./optional-packages/accessibility#dropdown-menu)
  that opens a menu of movement outcomes.
- An entity should have only one button for actions: not both a **More (...)** button and a drag
  handle menu button.
- An entity without a drag handle icon because it is implicitly draggable (such as a card) should
  still have a **More (...)** button.

This pattern works in many cases. Where it doesn't fit, let what is best for people using assistive
technologies guide you.

#### Simple cases

When an element has a small set of possible operations that need no input, add a menu item for each
outcome (such as "Move to top"). In this list, each drag handle is also a menu button:

<EmberDemo name="documentation/list" />

#### Complex cases

When an outcome needs more input, its menu item should open a modal dialog with a form to collect
it. In this tree, the "Move" item of each action menu opens a dialog that asks where to move the item:

<EmberDemo name="documentation/tree" />

A menu can also contain a form directly.

### Assistive names

Every interactive element needs a meaningful accessible name, which includes the name of the element
acted on: "Move task 'Clean dishes' to top of backlog", not "Move to top". With `DragHandleButton`,
put the item in `@label`:

```gts
<template>
  <DragHandleButton @label="Reorder {{@task.title}}" />
</template>
```

### Avoid directional controls

For most experiences, avoid moving things with arrow keys:

- Directional movement doesn't always make sense when you can't see the interface.
- [JAWS](https://www.freedomscientific.com/products/software/jaws/) users have to change screen
  reader mode to use arrow keys.
- Directional movement does not translate well to every experience.
- Complex operations can take many keystrokes.
- It takes a lot of code to get right.

Use accessible controls instead.

## 2. Tell the user what they achieved

Use live regions to announce changes to screen readers, both during and after an interaction.
Messages should name the moved item and its old and new positions. The
[live region package](./optional-packages/live-region) does this:

```ts
import { announce } from '@atlaskit/pragmatic-drag-and-drop-live-region';

announce('Task "Clean dishes" moved to list "Doing" from "Todo".');
```

<EmberDemo name="live-region/list-with-inline-buttons" />

## 3. Let the user easily continue

After an action, make it easy to keep working with the same entity: move focus back to the element
that triggered the action whenever possible, so the user doesn't have to navigate back. If that
element no longer exists, choose a new one with your best judgment.

### Automatic focus restoration

When an `{{#each}}` reorders items that have a stable identity (the same objects, or a `key=`),
Glimmer moves the existing DOM nodes instead of re-creating them, and a moved element keeps focus.
In the list above, moving an item with its menu keeps focus on the item's drag handle, with no extra
code.

### Manual focus restoration

When the element is re-created, focus is lost and you must restore it yourself. This happens when an
item moves to a new parent: say an avatar moves between two team columns, either by dragging or with
a **Swap team** button. The button in the new column is a new DOM element, not the one that had
focus.

Remember that the trigger had focus, and focus its replacement once it is rendered:

```gts
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import { modifier } from 'ember-modifier';

export default class Teams extends Component {
  @tracked teamOf: Record<string, 'a' | 'b'> = { alex: 'a' };
  pendingFocus: string | null = null;

  swap = (person: string, event: Event) => {
    // restore focus only if the button had it (pointer or keyboard)
    if (document.activeElement === event.currentTarget) this.pendingFocus = person;
    this.teamOf = { ...this.teamOf, [person]: this.teamOf[person] === 'a' ? 'b' : 'a' };
  };

  // on the new button: take focus if it was pending for this person
  restoreFocus = modifier((element: HTMLElement, [person]: [string]) => {
    if (this.pendingFocus === person) {
      this.pendingFocus = null;
      element.focus();
    }
  });

  <template>
    {{! render each column; in the person's current column: }}
    <button type="button" {{on "click" (fn this.swap "alex")}} {{this.restoreFocus "alex"}}>
      Swap team
    </button>
  </template>
}
```

## Related

- [Drag handle button](./optional-packages/accessibility)
- [Live region package](./optional-packages/live-region)
- [Atlassian's drag and drop design guidelines](https://atlassian.design/components/pragmatic-drag-and-drop/design-guidelines)
- [Atlassian's guidance on meaningful text](https://atlassian.design/foundations/accessibility#meaningful-text)

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/accessibility-guidelines) (Apache-2.0).
