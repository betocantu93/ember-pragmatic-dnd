// auto-scroll/examples/over-element.tsx without React or Ember: 30 scrollable columns of 50
// draggable cards that are also drop targets; every column, the board and the window auto-scroll.
import {
  draggable,
  dropTargetForElements,
} from '@atlaskit/pragmatic-drag-and-drop/adapter/element-adapter';
import {
  autoScrollForElements,
  autoScrollWindowForElements,
} from '@atlaskit/pragmatic-drag-and-drop-auto-scroll/element';

const board = document.querySelector<HTMLElement>('.as-board')!;
const container = board.querySelector<HTMLElement>('.as-column-container')!;
autoScrollForElements({ element: board });
autoScrollWindowForElements();
for (let c = 0; c < 30; c++) {
  const column = document.createElement('div');
  column.className = 'as-column';
  column.dataset['testid'] = `column-${c}`;
  const stack = document.createElement('div');
  stack.className = 'as-column__stack';
  for (let i = 0; i < 50; i++) {
    const card = document.createElement('div');
    card.className = 'as-card';
    card.dataset['testid'] = `column-${c}::item-${i}`;
    // as upstream's card.tsx: every card is draggable and a drop target
    draggable({ element: card });
    dropTargetForElements({ element: card });
    stack.append(card);
  }
  column.append(stack);
  autoScrollForElements({ element: column });
  container.append(column);
}
