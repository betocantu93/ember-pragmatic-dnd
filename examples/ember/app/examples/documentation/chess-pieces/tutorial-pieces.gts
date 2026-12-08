/**
 * The tutorial's pieces, one per step of `documentation/constellation/01-tutorial`:
 *
 * - `StaticPiece`: the starter code (`chessboard-starter-code.tsx`), not draggable
 * - `DraggablePiece`: step 1, `draggable()` and nothing else (`draggable-piece-in-place.tsx`)
 * - `PieceWithState`: step 1, fading while dragged (`draggable-piece-with-state.tsx`)
 * - `PieceWithData`: step 2, carrying its location and type (`draggable-piece-with-data.tsx`)
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import type { TOC } from '@ember/component/template-only';
import { draggable } from 'ember-pragmatic-dnd';
import { pieceImages, type Coord, type PieceType } from './shared.ts';
import './tutorial.css';

const image = (type: PieceType) => pieceImages[type].image;
const alt = (type: PieceType) => pieceImages[type].alt;

// draggable set to false to prevent dragging of the images
export const StaticPiece: TOC<{ Args: { type: PieceType } }> = <template>
  <img class="chess-tutorial-piece" src={{image @type}} alt={{alt @type}} draggable="false" />
</template>;

export const DraggablePiece: TOC<{ Args: { type: PieceType } }> = <template>
  <img class="chess-tutorial-piece" src={{image @type}} alt={{alt @type}} {{draggable}} />
</template>;

export class PieceWithState extends Component<{ Args: { type: PieceType } }> {
  @tracked dragging = false;

  onDragStart = () => {
    this.dragging = true;
  };
  onDrop = () => {
    this.dragging = false;
  };

  <template>
    <img
      class="chess-tutorial-piece {{if this.dragging 'is-dragging'}}"
      src={{image @type}}
      alt={{alt @type}}
      {{draggable onDragStart=this.onDragStart onDrop=this.onDrop}}
    />
  </template>
}

export class PieceWithData extends Component<{ Args: { type: PieceType; location: Coord } }> {
  @tracked dragging = false;

  getInitialData = () => ({ location: this.args.location, pieceType: this.args.type });
  onDragStart = () => {
    this.dragging = true;
  };
  onDrop = () => {
    this.dragging = false;
  };

  <template>
    <img
      class="chess-tutorial-piece {{if this.dragging 'is-dragging'}}"
      src={{image @type}}
      alt={{alt @type}}
      {{draggable getInitialData=this.getInitialData onDragStart=this.onDragStart onDrop=this.onDrop}}
    />
  </template>
}
