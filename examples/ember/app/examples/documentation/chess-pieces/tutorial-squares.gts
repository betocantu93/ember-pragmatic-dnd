/**
 * The tutorial's squares, one per step of `documentation/constellation/01-tutorial`:
 *
 * - `SquareDropTarget`: step 2, a drop target colored while dragged over (`square-drop-target.tsx`)
 * - `SquareWithHoveringColoring`: step 2, green/pink for valid/invalid moves
 *   (`square-with-hovering-coloring.tsx`)
 * - `SquareWithCanDrop`: step 2, not a target for the piece's own square (`square-with-can-drop.tsx`)
 * - `SquareWithData`: step 3, exposing its location to the monitor (`square-with-data.tsx`)
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { htmlSafe } from '@ember/template';
import { dropTargetForElements, type ElementDropTargetEventBasePayload } from 'ember-pragmatic-dnd';
import { canMove, isCoord, isEqualCoord, isPieceType, type Coord, type PieceRecord } from './shared.ts';
import './tutorial.css';

const background = (color: string) => htmlSafe(`background-color: ${color}`);
const isDark = (location: Coord) => (location[0] + location[1]) % 2 === 1;

export class SquareDropTarget extends Component<{ Args: { location: Coord }; Blocks: { default: [] } }> {
  @tracked isDraggedOver = false;

  get color(): string {
    if (this.isDraggedOver) return 'skyblue';
    return isDark(this.args.location) ? 'lightgrey' : 'white';
  }

  onDragEnter = () => {
    this.isDraggedOver = true;
  };
  onDragLeave = () => {
    this.isDraggedOver = false;
  };

  <template>
    <div
      class="chess-tutorial-square"
      style={{background this.color}}
      {{dropTargetForElements onDragEnter=this.onDragEnter onDragLeave=this.onDragLeave onDrop=this.onDragLeave}}
    >
      {{yield}}
    </div>
  </template>
}

type HoveredState = 'idle' | 'validMove' | 'invalidMove';

type SquareSignature = { Args: { location: Coord; pieces: PieceRecord[] }; Blocks: { default: [] } };

class ColoredSquare extends Component<SquareSignature> {
  @tracked state: HoveredState = 'idle';

  get color(): string {
    if (this.state === 'validMove') return 'lightgreen';
    if (this.state === 'invalidMove') return 'pink';
    return isDark(this.args.location) ? 'lightgrey' : 'white';
  }

  onDragEnter = ({ source }: ElementDropTargetEventBasePayload) => {
    const { location, pieceType } = source.data;
    if (!isCoord(location) || !isPieceType(pieceType)) return;
    this.state = canMove(location, this.args.location, pieceType, this.args.pieces) ? 'validMove' : 'invalidMove';
  };
  onDragLeave = () => {
    this.state = 'idle';
  };
}

export class SquareWithHoveringColoring extends ColoredSquare {
  <template>
    <div
      class="chess-tutorial-square"
      style={{background this.color}}
      {{dropTargetForElements onDragEnter=this.onDragEnter onDragLeave=this.onDragLeave onDrop=this.onDragLeave}}
    >
      {{yield}}
    </div>
  </template>
}

export class SquareWithCanDrop extends ColoredSquare {
  canDrop = ({ source }: { source: { data: Record<string, unknown> } }) => {
    const { location } = source.data;
    if (!isCoord(location)) return false;
    return !isEqualCoord(location, this.args.location);
  };

  <template>
    <div
      class="chess-tutorial-square"
      style={{background this.color}}
      {{dropTargetForElements
        canDrop=this.canDrop
        onDragEnter=this.onDragEnter
        onDragLeave=this.onDragLeave
        onDrop=this.onDragLeave
      }}
    >
      {{yield}}
    </div>
  </template>
}

export class SquareWithData extends SquareWithCanDrop {
  getData = () => ({ location: this.args.location });

  <template>
    <div
      class="chess-tutorial-square"
      style={{background this.color}}
      {{dropTargetForElements
        getData=this.getData
        canDrop=this.canDrop
        onDragEnter=this.onDragEnter
        onDragLeave=this.onDragLeave
        onDrop=this.onDragLeave
      }}
    >
      {{yield}}
    </div>
  </template>
}
