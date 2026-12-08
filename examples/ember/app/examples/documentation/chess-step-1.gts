/**
 * Tutorial, starter code (`documentation/examples/pieces/getting-started/chessboard-starter-code.tsx`):
 * a chessboard with a king and a pawn, nothing draggable yet.
 */
import type { TOC } from '@ember/component/template-only';
import { htmlSafe } from '@ember/template';
import { getSquares, tutorialPieces } from './chess-pieces/shared.ts';
import { StaticPiece } from './chess-pieces/tutorial-pieces.gts';

export const meta = {
  title: 'Tutorial: starter code',
  upstream: 'documentation/examples/pieces/getting-started/chessboard-starter-code.tsx',
};

const squares = getSquares(tutorialPieces);
const background = (isDark: boolean) => htmlSafe(`background-color: ${isDark ? 'lightgrey' : 'white'}`);

const Chessboard: TOC<object> = <template>
  <div class="chess-tutorial-board">
    {{#each squares as |square|}}
      <div class="chess-tutorial-square" style={{background square.isDark}}>
        {{#if square.piece}}<StaticPiece @type={{square.piece.type}} />{{/if}}
      </div>
    {{/each}}
  </div>
</template>;

export default Chessboard;
