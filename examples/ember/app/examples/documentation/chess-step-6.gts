/**
 * Tutorial, step 2 (`documentation/examples/pieces/getting-started/chessboard-colored-drop-targets.tsx`):
 * pieces carry their location and type, and squares turn green (valid move) or pink (invalid).
 */
import type { TOC } from '@ember/component/template-only';
import { getSquares, tutorialPieces } from './chess-pieces/shared.ts';
import { PieceWithData } from './chess-pieces/tutorial-pieces.gts';
import { SquareWithHoveringColoring } from './chess-pieces/tutorial-squares.gts';

export const meta = {
  title: 'Tutorial: colored drop targets',
  upstream: 'documentation/examples/pieces/getting-started/chessboard-colored-drop-targets.tsx',
};

const pieces = tutorialPieces;
const squares = getSquares(pieces);

const Chessboard: TOC<object> = <template>
  <div class="chess-tutorial-board">
    {{#each squares as |square|}}
      <SquareWithHoveringColoring @location={{square.location}} @pieces={{pieces}}>
        {{#if square.piece}}<PieceWithData @type={{square.piece.type}} @location={{square.location}} />{{/if}}
      </SquareWithHoveringColoring>
    {{/each}}
  </div>
</template>;

export default Chessboard;
