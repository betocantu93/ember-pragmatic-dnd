---
title: Get started
description: Install ember-pragmatic-dnd and build a draggable card and a drop target in a few lines.
---

# Get started

## Install

```sh
pnpm add ember-pragmatic-dnd @atlaskit/pragmatic-drag-and-drop
```

`@atlaskit/pragmatic-drag-and-drop` is a peer dependency: your app owns the one copy of the core (two
copies would each attach their own listeners to `document`). Add the optional packages you use:

```sh
pnpm add @atlaskit/pragmatic-drag-and-drop-hitbox        # closest edge, list items, trees
pnpm add @atlaskit/pragmatic-drag-and-drop-auto-scroll   # scroll containers during a drag
pnpm add @atlaskit/pragmatic-drag-and-drop-live-region   # screen reader announcements
pnpm add @atlaskit/pragmatic-drag-and-drop-flourish      # post-move flash
```

Requirements: Ember 5.8 or newer, a v2-addon-capable build (Embroider, or ember-auto-import 2).
Components and modifiers are imported by path: there is nothing to register.

## A draggable and a drop target

```gts
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import {
  draggable,
  dropTargetForElements,
  DraggableState,
  DropTargetState,
} from 'ember-pragmatic-dnd';

export default class Example extends Component {
  @tracked location: 'home' | 'away' = 'home';
  drag = new DraggableState();
  drop = new DropTargetState();

  getInitialData = () => ({ type: 'card' });
  canDrop = ({ source }) => source.data.type === 'card';
  onDrop = () => (this.location = this.location === 'home' ? 'away' : 'home');

  <template>
    <div class="card {{if this.drag.isDragging 'dragging'}}"
      {{draggable getInitialData=this.getInitialData state=this.drag}}
    >Drag me</div>

    <div class="zone {{if this.drop.isDraggedOver 'over'}}"
      {{dropTargetForElements canDrop=this.canDrop onDrop=this.onDrop state=this.drop}}
    >Drop here</div>
  </template>
}
```

- The modifiers take upstream's options (`getInitialData`, `canDrop`, `onDrop`, ...) except
  `element`, which is the element the modifier is on.
- Options are read when Pragmatic needs them, so passing a different function later just works:
  nothing is unregistered and registered again.
- `state=` is optional: `DraggableState` and `DropTargetState` are tracked, so templates update during
  the drag.

## Reacting to every drop: monitors

Most apps move data in one place, a monitor, rather than in every drop target:

```ts
import { monitorForElements } from 'ember-pragmatic-dnd';

export default class Board extends Component {
  monitor = monitorForElements(this, {
    canMonitor: ({ source }) => source.data.type === 'card',
    onDrop: ({ source, location }) => {
      const target = location.current.dropTargets[0];
      if (target) this.moveCard(source.data, target.data);
    },
  });
}
```

The monitor lives as long as `this`. `this.monitor` is a tracked `MonitorState`
(`isDragging`, `source`, `dropTargets`).

## Next

- [Tutorial](./tutorial): build a chessboard step by step.
- [Ember bindings](./ember): how the modifiers, monitors and state map to upstream.
- [Examples](./examples/): Atlassian's examples, ported.
