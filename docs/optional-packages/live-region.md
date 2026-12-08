---
title: Live region
description: Announce messages to screen reader users, such as the outcome of a move, with the framework-agnostic live region package.
---

# Live region

`@atlaskit/pragmatic-drag-and-drop-live-region` announces messages to assistive technology, for the
[post-drop announcements](../accessibility-guidelines#_2-tell-the-user-what-they-achieved) of
alternative (non-drag) flows. It depends on no view library and no other `@atlaskit` package, so
Ember uses it directly.

```bash
pnpm add @atlaskit/pragmatic-drag-and-drop-live-region
```

Reorder the list with its buttons; with a screen reader on, each move is announced:

<EmberDemo name="live-region/list-with-inline-buttons" />

## Announce a message

`announce` announces a message to assistive technology.

One live region is created on first use and reused. It has `role="alert"`, which is the same as:

- `aria-live="assertive"`: messages are announced immediately, interrupting any message being
  announced
- `aria-atomic="true"`: messages are always read in full

```ts
import { announce } from '@atlaskit/pragmatic-drag-and-drop-live-region';

announce('Task "Clean dishes" moved to list "Doing" from "Todo".');
```

## Clean up the live region

`cleanup` removes the live region from the DOM. If there is none, it does nothing (no error), so it
is safe to call optimistically. In Ember, call it when the component that announces is destroyed:

```ts
import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import { registerDestructor } from '@ember/destroyable';
import { announce, cleanup } from '@atlaskit/pragmatic-drag-and-drop-live-region';

export default class TaskList extends Component {
  constructor(owner: Owner, args: object) {
    super(owner, args);
    registerDestructor(this, cleanup);
  }

  moveTask = (task: Task, from: List, to: List) => {
    // ... update your data
    announce(`Task "${task.title}" moved to list "${to.name}" from "${from.name}".`);
  };
}
```

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/optional-packages/live-region/about) (Apache-2.0).
