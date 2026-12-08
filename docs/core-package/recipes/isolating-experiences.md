---
title: Isolating experiences
description: Limit what can be dropped on a drop target and which drags a monitor listens to, and keep several instances of the same experience on one page apart.
---

# Isolating experiences

By default a [drop target](../drop-targets) accepts any draggable, and a [monitor](../monitors)
listens to every drag operation. Use `canDrop` to limit what can be dropped on a drop target, and
`canMonitor` to limit which drags a monitor listens to.

::: info
A drop target's `canDrop` is called repeatedly during a drag. A monitor's `canMonitor` is called only
once, as the drag starts (or when the monitor is created, if that is during a drag).
:::

## Entity matching

### Simple "type" checking

A common pattern is to only accept, or listen to, draggables of a certain type:

```gts
import Component from '@glimmer/component';
import { draggable } from 'ember-pragmatic-dnd';

export default class Card extends Component<{ Args: { cardId: string; columnId: string } }> {
  getInitialData = () => ({
    cardId: this.args.cardId,
    columnId: this.args.columnId,
    // this is a "card"
    type: 'card',
  });

  <template>
    <div {{draggable getInitialData=this.getInitialData}}>{{@cardId}}</div>
  </template>
}
```

```gts
import Component from '@glimmer/component';
import {
  dropTargetForElements,
  monitorForElements,
  type ElementDropTargetGetFeedbackArgs,
} from 'ember-pragmatic-dnd';

export default class Column extends Component<{ Args: { columnId: string } }> {
  // only listen to drags of cards
  monitor = monitorForElements(this, {
    canMonitor: ({ source }) => source.data.type === 'card',
  });

  getData = () => ({ columnId: this.args.columnId });
  // only allow dropping cards
  canDrop = ({ source }: ElementDropTargetGetFeedbackArgs) => source.data.type === 'card';

  <template>
    <div {{dropTargetForElements getData=this.getData canDrop=this.canDrop}}>{{yield}}</div>
  </template>
}
```

For type-safe checks, see [typing data](./typing-data).

### More complex data checking

To only accept cards that started in this column:

```ts
canDrop = ({ source }: ElementDropTargetGetFeedbackArgs) =>
  source.data.type === 'card' && source.data.columnId === this.args.columnId;

monitor = monitorForElements(this, {
  // only listen to drags of cards that started in this column
  canMonitor: ({ source }) =>
    source.data.type === 'card' && source.data.columnId === this.args.columnId,
});
```

## Isolating experiences

You might render the same experience several times on a page (two boards, say) and need them not to
affect each other. Unique ids per entity (such as `columnId`) would be enough, but often the same
logical entity (a "card") appears in several places.

Then give each experience a unique identifier and check against it. Anything unique works, from a
DOM node to a `Symbol`.

### A parent-child relationship

```ts
canDrop = ({ source, element }: ElementDropTargetGetFeedbackArgs) => {
  // the previous check
  if (source.data.type !== 'card' || source.data.columnId !== this.args.columnId) return false;
  // only accept elements that are inside this drop target
  return element.contains(source.element);
};
```

### A shared parent

```ts
canDrop = ({ source, element }: ElementDropTargetGetFeedbackArgs) => {
  if (source.data.type !== 'card' || source.data.columnId !== this.args.columnId) return false;
  // only accept drops when the drop target and the draggable are in the same board element
  return element.closest('.board') === source.element.closest('.board');
};
```

### A unique instance id

The same as "a shared parent", with a unique value instead of DOM nodes. In React this is a context
value; in Ember, the experience's root component creates a `Symbol` and passes it down as an arg (or
yields it):

```gts
import Component from '@glimmer/component';
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
  type ElementDropTargetGetFeedbackArgs,
} from 'ember-pragmatic-dnd';

class Card extends Component<{ Args: { cardId: string; columnId: string; instanceId: symbol } }> {
  getInitialData = () => ({
    type: 'card',
    cardId: this.args.cardId,
    columnId: this.args.columnId,
    instanceId: this.args.instanceId,
  });

  <template>
    <div {{draggable getInitialData=this.getInitialData}}>Card: {{@cardId}}</div>
  </template>
}

class Column extends Component<{ Args: { columnId: string; instanceId: symbol } }> {
  getData = () => ({ columnId: this.args.columnId });

  canDrop = ({ source }: ElementDropTargetGetFeedbackArgs) => {
    if (source.data.type !== 'card' || source.data.columnId !== this.args.columnId) return false;
    // only accept drops from within this experience
    return source.data.instanceId === this.args.instanceId;
  };

  <template>
    <div {{dropTargetForElements getData=this.getData canDrop=this.canDrop}}>
      <Card @cardId="hello" @columnId={{@columnId}} @instanceId={{@instanceId}} />
    </div>
  </template>
}

// every <Board /> is isolated from the others
export default class Board extends Component {
  instanceId = Symbol('instance-id');

  monitor = monitorForElements(this, {
    canMonitor: ({ source }) => source.data.instanceId === this.instanceId,
  });

  <template>
    <Column @columnId="first" @instanceId={{this.instanceId}} />
  </template>
}
```

The ported [List example](../../examples/list) isolates its instances this way.

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package/recipes/isolating-experiences) (Apache-2.0).
