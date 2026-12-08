---
title: Tutorial
description: Build a chessboard with draggable pieces, step by step, to learn draggables, drop targets and monitors in Ember.
---

# Tutorial

This tutorial walks through the basic pieces of Pragmatic drag and drop:
[draggables](./core-package/adapters/element), [drop targets](./core-package/drop-targets) and
[monitors](./core-package/monitors). To see how they work together, we'll build a chessboard with
draggable pieces. Every demo on this page is live.

For installation, see [Get started](./get-started).

## Starter code

Here is the board we'll work on. None of the pieces can be dragged yet.

<EmberDemo name="documentation/chess-step-1" />

## Step 1: Making the pieces draggable

The `draggable` modifier attaches draggable behavior to its element. It takes the same options as
upstream's `draggable()` function, except `element`, and it is unregistered when the element goes away:

```gts
import { draggable } from 'ember-pragmatic-dnd';

const Piece = <template>
  <img class="piece" src={{@image}} alt={{@alt}} {{draggable}} />
</template>;
```

Our piece now behaves like this (try dragging it around):

<EmberDemo name="documentation/chess-step-2" />

The piece can be dragged, but it stays in place while dragged, so it doesn't feel 'picked up'. To make
it fade while dragged, set tracked state from the `onDragStart` and `onDrop` options:

```gts
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { draggable } from 'ember-pragmatic-dnd';

class Piece extends Component {
  @tracked dragging = false; // NEW

  onDragStart = () => (this.dragging = true); // NEW
  onDrop = () => (this.dragging = false); // NEW

  <template>
    <img
      class="piece {{if this.dragging 'is-dragging'}}"
      src={{@image}}
      alt={{@alt}}
      {{draggable onDragStart=this.onDragStart onDrop=this.onDrop}}
    />
  </template>
}
```

(`DraggableState` does the same bookkeeping for you: `state=this.drag`, then `this.drag.isDragging`.
See [Tracked state](./core-package/tracked-state).)

Now the piece fades while dragged. 🥳

<EmberDemo name="documentation/chess-step-3" />

Now let's add it to the board:

<EmberDemo name="documentation/chess-step-4" />

The full options of `draggable` are on the [element adapter page](./core-package/adapters/element).

## Step 2: Making the squares drop targets

Now we want the board's squares to be places a piece can be dropped on. For this we use the
`dropTargetForElements` modifier. Let's turn the squares into their own component:

```gts
import { dropTargetForElements } from 'ember-pragmatic-dnd';

class Square extends Component {
  @tracked isDraggedOver = false;

  get color() {
    if (this.isDraggedOver) return 'skyblue';
    const isDark = (this.args.location[0] + this.args.location[1]) % 2 === 1;
    return isDark ? 'lightgrey' : 'white';
  }

  onDragEnter = () => (this.isDraggedOver = true);
  onDragLeave = () => (this.isDraggedOver = false);

  <template>
    <div
      class="square"
      style={{background this.color}}
      {{dropTargetForElements
        onDragEnter=this.onDragEnter
        onDragLeave=this.onDragLeave
        onDrop=this.onDragLeave
      }}
    >
      {{yield}}
    </div>
  </template>
}
```

The squares now highlight when dragged over:

<EmberDemo name="documentation/chess-step-5" />

To go further, let's color the square green when the piece can move there and pink when it can't.
First, the piece attaches its type and location to the drag with `getInitialData`:

```gts
class Piece extends Component {
  getInitialData = () => ({ location: this.args.location, pieceType: this.args.type }); // NEW
  // ...
  <template>
    <img ... {{draggable getInitialData=this.getInitialData onDragStart=this.onDragStart onDrop=this.onDrop}} />
  </template>
}
```

Drop targets receive that data as `source.data`. A `canMove` function decides whether a piece can move
to a square. Pragmatic's data is untyped (`Record<string, unknown>`), so type guards (`isCoord`,
`isPieceType`) narrow it first:

```ts
type HoveredState = 'idle' | 'validMove' | 'invalidMove';

class Square extends Component {
  @tracked state: HoveredState = 'idle';

  onDragEnter = ({ source }) => {
    // source is the piece being dragged over the drop target
    const { location, pieceType } = source.data;
    if (!isCoord(location) || !isPieceType(pieceType)) return;
    this.state = canMove(location, this.args.location, pieceType, this.args.pieces)
      ? 'validMove'
      : 'invalidMove';
  };
  onDragLeave = () => (this.state = 'idle');

  get color() {
    if (this.state === 'validMove') return 'lightgreen';
    if (this.state === 'invalidMove') return 'pink';
    return isDark(this.args.location) ? 'lightgrey' : 'white';
  }
}
```

Squares now show whether a move is valid:

<EmberDemo name="documentation/chess-step-6" />

The same data can stop the square a piece starts on from being a drop target at all, with `canDrop`:

```ts
canDrop = ({ source }) => {
  const { location } = source.data;
  if (!isCoord(location)) return false;
  return !isEqualCoord(location, this.args.location);
};
```

```hbs
{{dropTargetForElements canDrop=this.canDrop onDragEnter=this.onDragEnter ...}}
```

The piece's own square no longer changes color and can't be dropped on:

<EmberDemo name="documentation/chess-step-7" />

The full options are on the [drop targets page](./core-package/drop-targets).

## Step 3: Moving the pieces

Finally, pieces should move when dropped. For that we use a monitor: monitors observe drag
operations from anywhere, so the board can handle every drop without passing state into the squares.

First the squares expose their location with `getData`:

```gts
class Square extends Component {
  getData = () => ({ location: this.args.location }); // NEW
  // ...
  <template>
    <div ... {{dropTargetForElements getData=this.getData canDrop=this.canDrop ...}}>
```

Then the board registers a monitor. `monitorForElements(this, ...)` lives as long as the board:

```gts
import { monitorForElements } from 'ember-pragmatic-dnd';

export default class Chessboard extends Component {
  @tracked pieces: PieceRecord[] = [
    { type: 'king', location: [3, 2] },
    { type: 'pawn', location: [1, 6] },
  ];

  constructor(owner, args) {
    super(owner, args);
    monitorForElements(this, {
      onDrop: ({ source, location }) => {
        const destination = location.current.dropTargets[0];
        // if dropped outside of any drop targets
        if (!destination) return;
        const destinationLocation = destination.data.location;
        const sourceLocation = source.data.location;
        const pieceType = source.data.pieceType;
        if (!isCoord(destinationLocation) || !isCoord(sourceLocation) || !isPieceType(pieceType)) return;

        const piece = this.pieces.find((p) => isEqualCoord(p.location, sourceLocation));
        const restOfPieces = this.pieces.filter((p) => p !== piece);
        if (canMove(sourceLocation, destinationLocation, pieceType, this.pieces) && piece) {
          // moving the piece!
          this.pieces = [{ type: piece.type, location: destinationLocation }, ...restOfPieces];
        }
      },
    });
  }
}
```

Unlike upstream's React version, the monitor doesn't need to be re-created when `pieces` changes:
its callbacks read `this.pieces` when a drop happens.

And voilà, a chessboard with moving pieces:

<EmberDemo name="documentation/chess-step-8" />

Monitors are documented on the [monitors page](./core-package/monitors). The complete
[chess example](./examples/chess) adds every piece and shows valid moves while dragging.

## Now it's your turn

You're ready to build your own: browse the [examples](./examples/) or read the
[core package](./core-package/) docs.

Adapted from [Pragmatic drag and drop's tutorial](https://atlassian.design/components/pragmatic-drag-and-drop/tutorial) (Apache-2.0).
