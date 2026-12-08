/**
 * Tutorial, step 1 (`documentation/examples/pieces/getting-started/draggable-piece-in-place.tsx`):
 * a king made draggable with `{{draggable}}`, nothing else.
 */
import type { TOC } from '@ember/component/template-only';
import { DraggablePiece } from './chess-pieces/tutorial-pieces.gts';

export const meta = {
  title: 'Tutorial: draggable piece',
  upstream: 'documentation/examples/pieces/getting-started/draggable-piece-in-place.tsx',
};

const King: TOC<object> = <template><DraggablePiece @type="king" /></template>;

export default King;
