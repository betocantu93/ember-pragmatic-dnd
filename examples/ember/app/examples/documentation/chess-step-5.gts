/**
 * Tutorial, step 2 (`documentation/examples/pieces/getting-started/chessboard-drop-target.tsx`):
 * every square is a drop target, colored while dragged over.
 */
import type { TOC } from '@ember/component/template-only';
import { getSquares, tutorialPieces } from './chess-pieces/shared.ts';
import { PieceWithState } from './chess-pieces/tutorial-pieces.gts';
import { SquareDropTarget } from './chess-pieces/tutorial-squares.gts';

export const meta = {
  title: 'Tutorial: squares as drop targets',
  upstream: 'documentation/examples/pieces/getting-started/chessboard-drop-target.tsx',
};

const squares = getSquares(tutorialPieces);

const Chessboard: TOC<object> = <template>
  <div class="chess-tutorial-board">
    {{#each squares as |square|}}
      <SquareDropTarget @location={{square.location}}>
        {{#if square.piece}}<PieceWithState @type={{square.piece.type}} />{{/if}}
      </SquareDropTarget>
    {{/each}}
  </div>
</template>;

export default Chessboard;
