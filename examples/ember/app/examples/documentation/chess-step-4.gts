/**
 * Tutorial, step 1 (`documentation/examples/pieces/getting-started/chessboard-draggable.tsx`):
 * the draggable pieces on the board.
 */
import type { TOC } from '@ember/component/template-only';
import { htmlSafe } from '@ember/template';
import { getSquares, tutorialPieces } from './chess-pieces/shared.ts';
import { PieceWithState } from './chess-pieces/tutorial-pieces.gts';

export const meta = {
  title: 'Tutorial: draggable pieces on the board',
  upstream: 'documentation/examples/pieces/getting-started/chessboard-draggable.tsx',
};

const squares = getSquares(tutorialPieces);
const background = (isDark: boolean) => htmlSafe(`background-color: ${isDark ? 'lightgrey' : 'white'}`);

const Chessboard: TOC<object> = <template>
  <div class="chess-tutorial-board">
    {{#each squares as |square|}}
      <div class="chess-tutorial-square" style={{background square.isDark}}>
        {{#if square.piece}}<PieceWithState @type={{square.piece.type}} />{{/if}}
      </div>
    {{/each}}
  </div>
</template>;

export default Chessboard;
