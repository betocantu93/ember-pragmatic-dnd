/**
 * Port of `auto-scroll/examples/pieces/board.tsx` (and `board-context.ts`): a board of 30
 * scrollable columns of 50 cards. Upstream passes the auto-scroll registration functions down
 * through a React context; here the examples pass the auto-scroll modifiers as args.
 */
import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import type { ModifierLike } from '@glint/template';
import { autoScrollWindowForElements } from 'ember-pragmatic-dnd/auto-scroll/element';
import Card, { type TItem } from './card.gts';
import './board.css';

/** What upstream's `BoardContext` provides. */
export interface BoardContext {
  autoScrollColumn: ModifierLike<{ Element: Element }>;
  autoScrollBoard: ModifierLike<{ Element: Element }>;
}

type TColumn = { id: string; items: TItem[] };

function getColumns({ count }: { count: number }): TColumn[] {
  return Array.from({ length: count }, (_, columnIndex) => {
    const columnId = `column-${columnIndex}`;
    const items = Array.from({ length: 50 }, (_, itemIndex) => ({ id: `${columnId}::item-${itemIndex}` }));
    return { id: columnId, items };
  });
}

export default class Board extends Component<{ Args: BoardContext }> {
  columns = getColumns({ count: 30 });

  constructor(owner: Owner, args: BoardContext) {
    super(owner, args);
    autoScrollWindowForElements(this);
  }

  <template>
    <div class="as-board" {{@autoScrollBoard}}>
      <div class="as-column-container">
        {{#each this.columns as |column|}}
          <div class="as-column" data-testid={{column.id}} {{@autoScrollColumn}}>
            <div class="as-column__stack">
              {{#each column.items as |item|}}
                <Card @item={{item}} />
              {{/each}}
            </div>
          </div>
        {{/each}}
      </div>
    </div>
  </template>
}
