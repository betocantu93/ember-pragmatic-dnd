/**
 * Tutorial, step 1 (`documentation/examples/pieces/getting-started/draggable-piece-with-state.tsx`):
 * the king fades while it is being dragged (`onDragStart`/`onDrop` set tracked state).
 */
import type { TOC } from '@ember/component/template-only';
import { PieceWithState } from './chess-pieces/tutorial-pieces.gts';

export const meta = {
  title: 'Tutorial: draggable piece with state',
  upstream: 'documentation/examples/pieces/getting-started/draggable-piece-with-state.tsx',
};

const King: TOC<object> = <template><PieceWithState @type="king" /></template>;

export default King;
