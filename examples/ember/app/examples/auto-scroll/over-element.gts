/**
 * Port of `auto-scroll/examples/over-element.tsx`: the board and its columns auto-scroll while a
 * card is dragged over them (`autoScrollForElements`), and so does the window.
 */
import type { TOC } from '@ember/component/template-only';
import { autoScrollForElements } from 'ember-pragmatic-dnd/auto-scroll/element';
import Board from './pieces/board.gts';

export const meta = { title: 'Over element', upstream: 'auto-scroll/examples/over-element.tsx' };

const OverElement: TOC<object> = <template>
  <Board @autoScrollColumn={{autoScrollForElements}} @autoScrollBoard={{autoScrollForElements}} />
</template>;

export default OverElement;
