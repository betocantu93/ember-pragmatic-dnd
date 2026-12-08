/**
 * Port of `documentation/examples/chess.tsx` (+ `pieces/chess/{piece,square}.tsx`), the finished
 * chessboard of the tutorial: drag the king or the pawn; while dragging, the squares it can move to
 * show a dot, and a square turns green (valid move) or pink (invalid) while dragged over.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { htmlSafe } from '@ember/template';
import type Owner from '@ember/owner';
import { draggable, dropTargetForElements, monitorForElements } from 'ember-pragmatic-dnd';
import {
  canMove,
  getSquares,
  icon,
  isCoord,
  isEqualCoord,
  isPieceType,
  pieceImages,
  type Coord,
  type PieceRecord,
  type PieceType,
} from './chess-pieces/shared.ts';
import './chess.css';

export const meta = { title: 'Chess', upstream: 'documentation/examples/chess.tsx' };

class Piece extends Component<{ Args: { location: Coord; pieceType: PieceType } }> {
  @tracked dragging = false;

  get image() {
    return pieceImages[this.args.pieceType];
  }

  getInitialData = () => ({ type: 'grid-item', location: this.args.location, pieceType: this.args.pieceType });
  onDragStart = () => {
    this.dragging = true;
  };
  onDrop = () => {
    this.dragging = false;
  };

  <template>
    <img
      class="chess-piece {{if this.dragging 'is-hidden'}}"
      src={{this.image.image}}
      alt={{this.image.alt}}
      {{draggable getInitialData=this.getInitialData onDragStart=this.onDragStart onDrop=this.onDrop}}
    />
  </template>
}

type State = { pieceSelected: false } | { pieceSelected: true; isDraggedOver: boolean; isValidMove: boolean };

const circleStyle = `background-image: url('${icon('circle.svg')}');`;

class Square extends Component<{
  Args: { pieces: PieceRecord[]; location: Coord };
  Blocks: { default: [] };
}> {
  @tracked state: State = { pieceSelected: false };

  constructor(owner: Owner, args: { pieces: PieceRecord[]; location: Coord }) {
    super(owner, args);
    monitorForElements(this, {
      onDragStart: ({ source }) => {
        const { location: sourceLocation, pieceType } = source.data;
        const { location, pieces } = this.args;
        if (!isCoord(sourceLocation) || !isPieceType(pieceType) || isEqualCoord(sourceLocation, location)) {
          return;
        }
        this.state = {
          pieceSelected: true,
          isDraggedOver: false,
          isValidMove: canMove(sourceLocation, location, pieceType, pieces),
        };
      },
      onDrop: () => {
        this.state = { pieceSelected: false };
      },
    });
  }

  getData = () => ({ location: this.args.location });
  getDropEffect = () => 'move' as const;
  canDrop = ({ source }: { source: { data: Record<string, unknown> } }) =>
    source.data['type'] === 'grid-item' &&
    isCoord(source.data['location']) &&
    !isEqualCoord(source.data['location'], this.args.location);
  onDragEnter = () => {
    this.state = { ...this.state, isDraggedOver: true } as State;
  };
  onDragLeave = () => {
    this.state = { ...this.state, isDraggedOver: false } as State;
  };

  get colour(): string {
    const { state } = this;
    if (state.pieceSelected && state.isValidMove && state.isDraggedOver) return 'lightgreen';
    if (state.pieceSelected && !state.isValidMove && state.isDraggedOver) return 'pink';
    const [row, col] = this.args.location;
    return (row + col) % 2 === 1 ? 'lightgrey' : 'white';
  }

  get style() {
    const { state } = this;
    const circle = state.pieceSelected && state.isValidMove ? circleStyle : '';
    return htmlSafe(`${circle} background-color: ${this.colour};`);
  }

  <template>
    <div
      class="chess-square"
      style={{this.style}}
      {{dropTargetForElements
        getData=this.getData
        getDropEffect=this.getDropEffect
        canDrop=this.canDrop
        onDragEnter=this.onDragEnter
        onDragLeave=this.onDragLeave
      }}
    >
      {{yield}}
    </div>
  </template>
}

export default class Chessboard extends Component {
  @tracked pieces: PieceRecord[] = [
    { type: 'king', location: [3, 3] },
    { type: 'pawn', location: [1, 6] },
  ];

  constructor(owner: Owner, args: object) {
    super(owner, args);
    monitorForElements(this, {
      onDrop: ({ source, location }) => {
        const destination = location.current.dropTargets[0];
        if (!destination) return;
        const destinationLocation = destination.data['location'];
        const sourceLocation = source.data['location'];
        const pieceType = source.data['pieceType'];

        if (!isCoord(destinationLocation) || !isCoord(sourceLocation) || !isPieceType(pieceType)) return;

        const pieces = this.pieces;
        const piece = pieces.find((p) => isEqualCoord(p.location, sourceLocation));
        const restOfPieces = pieces.filter((p) => p !== piece);

        if (canMove(sourceLocation, destinationLocation, pieceType, pieces) && piece !== undefined) {
          this.pieces = [{ type: piece.type, location: destinationLocation }, ...restOfPieces];
        }
      },
    });
  }

  get squares() {
    return getSquares(this.pieces);
  }

  <template>
    <div class="chess-board">
      {{#each this.squares key="key" as |square|}}
        <Square @pieces={{this.pieces}} @location={{square.location}}>
          {{#if square.piece}}
            <Piece @location={{square.location}} @pieceType={{square.piece.type}} />
          {{/if}}
        </Square>
      {{/each}}
    </div>
  </template>
}
