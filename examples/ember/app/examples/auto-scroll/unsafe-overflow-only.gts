/**
 * Port of `auto-scroll/examples/unsafe-overflow-only.tsx`: the board and its columns only use the
 * overflow auto-scroller (`unsafeOverflowAutoScrollForElements`), so they scroll while a card is
 * dragged outside of them (above and below a column; all around the board).
 */
import type { TOC } from '@ember/component/template-only';
import { unsafeOverflowAutoScrollForElements } from 'ember-pragmatic-dnd/auto-scroll/unsafe-overflow/element';
import Board from './pieces/board.gts';

export const meta = {
  title: 'Unsafe overflow only',
  upstream: 'auto-scroll/examples/unsafe-overflow-only.tsx',
};

// allow auto scrolling all around the board
const getBoardOverflow = () => ({
  forTopEdge: { top: 6000, right: 6000, left: 6000 },
  forRightEdge: { top: 6000, right: 6000, bottom: 6000 },
  forBottomEdge: { right: 6000, bottom: 6000, left: 6000 },
  forLeftEdge: { top: 6000, left: 6000, bottom: 6000 },
});

// allow auto scrolling above and below the column
const getColumnOverflow = () => ({
  forTopEdge: { top: 6000, right: 0, left: 0 },
  forBottomEdge: { right: 0, bottom: 6000, left: 0 },
});

const UnsafeOverflowOnly: TOC<object> = <template>
  <Board
    @autoScrollBoard={{modifier unsafeOverflowAutoScrollForElements getOverflow=getBoardOverflow}}
    @autoScrollColumn={{modifier unsafeOverflowAutoScrollForElements getOverflow=getColumnOverflow}}
  />
</template>;

export default UnsafeOverflowOnly;
