---
title: Typing data
description: Get safe types for draggable and drop target data with type guards or a runtime schema, and what the TData parameters of the tracked state classes mean.
---

# Typing data

Draggable data (`getInitialData`) and drop target data (`getData`) are typed as
`Record<string | symbol, unknown>`. The loose type is deliberate: draggables and drop targets are
spread across an interface, with no guarantee about which ones exist or what their data looks like
(a similar problem to typing form data).

```ts
onDrop = ({ source }: ElementDropTargetEventBasePayload) => {
  // `cardId` is `unknown`
  const cardId = source.data.cardId;
  // check it before using it
  if (typeof cardId !== 'string') return;
  // handle the drop
};
```

## Helper functions

The recommended pattern for safe `data` types is a pair of small helpers: one that builds the data,
one that checks it (a type guard). A private `Symbol` key guarantees the whole object was built by
your helper.

```ts
// app/components/card-data.ts
const privateKey = Symbol('Card');

export type CardData = {
  [privateKey]: true;
  cardId: string;
};

export function getCardData(data: Omit<CardData, typeof privateKey>): CardData {
  return { [privateKey]: true, ...data };
}

export function isCardData(data: Record<string | symbol, unknown>): data is CardData {
  return data[privateKey] === true;
}
```

```gts
import Component from '@glimmer/component';
import {
  draggable,
  dropTargetForElements,
  type ElementDropTargetEventBasePayload,
  type ElementDropTargetGetFeedbackArgs,
} from 'ember-pragmatic-dnd';
import { getCardData, isCardData } from './card-data.ts';

export default class Card extends Component<{ Args: { id: string } }> {
  getInitialData = () => getCardData({ cardId: this.args.id });

  // only allow dropping cards
  canDrop = ({ source }: ElementDropTargetGetFeedbackArgs) => isCardData(source.data);

  onDrop = ({ source }: ElementDropTargetEventBasePayload) => {
    if (!isCardData(source.data)) return;
    // source.data is now a CardData
    console.log(source.data.cardId);
  };

  <template>
    <div
      {{draggable getInitialData=this.getInitialData}}
      {{dropTargetForElements canDrop=this.canDrop onDrop=this.onDrop}}
    >Card {{@id}}</div>
  </template>
}
```

The ported [List example](../../examples/list) uses this pattern (`getItemData` / `isItemData`).

## Runtime schemas (zod)

A runtime validation library such as [zod](https://zod.dev/) works too:

```ts
import { z } from 'zod';

const CardSchema = z.object({ cardId: z.string() });
type CardData = z.infer<typeof CardSchema>;

// in the component
getInitialData = (): CardData => ({ cardId: this.args.id });

canDrop = ({ source }: ElementDropTargetGetFeedbackArgs) => CardSchema.safeParse(source.data).success;

onDrop = ({ source }: ElementDropTargetEventBasePayload) => {
  const result = CardSchema.safeParse(source.data);
  if (!result.success) return;
  // result.data is a CardData
  console.log(result.data.cardId);
};
```

## `TData` on the tracked state classes

`DraggableState<TData>` and `DropTargetState<TData>` take a type parameter for their `data` field.
It is a _declaration_ of what your own `getInitialData` / `getData` return, not a check: the state
object belongs to one draggable or drop target, so its data is the data you attach there.

```ts
drag = new DraggableState<CardData>();
// this.drag.data is CardData | null
```

`source.data` in callbacks comes from _whatever_ is being dragged, so keep narrowing it with a type
guard.

## Why no generics on the functions

Upstream considered a generic, such as `dropTargetForElements<{ cardId: string }>(...)`, and decided
against it:

- Draggables and drop targets live in disconnected files and parts of the interface, with no
  guarantee that the pieces you expect exist, or provide the data shape you expect.
- Some pieces might use no generic or the wrong one, leading to runtime errors.
- A single handler that deals with several kinds of data gets complicated.
- `onDrop` is called for _every_ drop, so a generic would not always be accurate.

A built-in guard (an imaginary `acceptData(): data is Card` option) would still need a runtime check,
just in a separate place, and split `canDrop` logic in two. Doing the check yourself in `canDrop`
and `onDrop` is simpler:

```ts
canDrop = ({ source }: ElementDropTargetGetFeedbackArgs) =>
  isCardData(source.data) && source.data.instanceId === this.instanceId;

onDrop = ({ source }: ElementDropTargetEventBasePayload) => {
  if (!isCardData(source.data)) return;
  // source.data is typed
};
```

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package/recipes/typing-data) (Apache-2.0).
