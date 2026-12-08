/**
 * Tutorial, step 3 (`documentation/examples/pieces/getting-started/chessboard-monitor.tsx`):
 * a monitor on the board moves a piece when it is dropped on a square it can move to.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import type Owner from '@ember/owner';
import { monitorForElements } from 'ember-pragmatic-dnd';
import {
  canMove,
  getSquares,
  isCoord,
  isEqualCoord,
  isPieceType,
  tutorialPieces,
  type PieceRecord,
} from './chess-pieces/shared.ts';
import { PieceWithData } from './chess-pieces/tutorial-pieces.gts';
import { SquareWithData } from './chess-pieces/tutorial-squares.gts';

export const meta = {
  title: 'Tutorial: moving the pieces',
  upstream: 'documentation/examples/pieces/getting-started/chessboard-monitor.tsx',
};

export default class Chessboard extends Component {
  @tracked pieces: PieceRecord[] = tutorialPieces;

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
    <div class="chess-tutorial-board">
      {{#each this.squares key="key" as |square|}}
        <SquareWithData @location={{square.location}} @pieces={{this.pieces}}>
          {{#if square.piece}}<PieceWithData @type={{square.piece.type}} @location={{square.location}} />{{/if}}
        </SquareWithData>
      {{/each}}
    </div>
  </template>
}
