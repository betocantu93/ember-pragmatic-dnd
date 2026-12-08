/**
 * Tutorial, step 2 (`documentation/examples/pieces/getting-started/chessboard-drop-targets-can-drop.tsx`):
 * a piece's own square is not a drop target for it (`canDrop`).
 */
import type { TOC } from '@ember/component/template-only';
import { getSquares, tutorialPieces } from './chess-pieces/shared.ts';
import { PieceWithData } from './chess-pieces/tutorial-pieces.gts';
import { SquareWithCanDrop } from './chess-pieces/tutorial-squares.gts';

export const meta = {
  title: 'Tutorial: drop targets with canDrop',
  upstream: 'documentation/examples/pieces/getting-started/chessboard-drop-targets-can-drop.tsx',
};

const pieces = tutorialPieces;
const squares = getSquares(pieces);

const Chessboard: TOC<object> = <template>
  <div class="chess-tutorial-board">
    {{#each squares as |square|}}
      <SquareWithCanDrop @location={{square.location}} @pieces={{pieces}}>
        {{#if square.piece}}<PieceWithData @type={{square.piece.type}} @location={{square.location}} />{{/if}}
      </SquareWithCanDrop>
    {{/each}}
  </div>
</template>;

export default Chessboard;
