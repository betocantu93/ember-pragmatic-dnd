/**
 * Port of `live-region/examples/01-list-with-inline-buttons.tsx`: a list reordered with "move up"
 * and "move down" buttons, each move announced through the live region.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { registerDestructor } from '@ember/destroyable';
import type Owner from '@ember/owner';
import type { TOC } from '@ember/component/template-only';
import { announce, cleanup } from '@atlaskit/pragmatic-drag-and-drop-live-region';
import { IconButton } from '#app/lib/ui/button.gts';
import './list-with-inline-buttons.css';

export const meta = {
  title: 'List with inline buttons',
  upstream: 'live-region/examples/01-list-with-inline-buttons.tsx',
};

type ItemData = { id: string; label: string };

const defaultItems: ItemData[] = [
  { id: 'item-a', label: 'Item A' },
  { id: 'item-b', label: 'Item B' },
  { id: 'item-c', label: 'Item C' },
];

// `@atlaskit/icon/core/arrow-up` and `arrow-down`
const ArrowIcon: TOC<{ Args: { direction: 'up' | 'down' } }> = <template>
  <svg class="lr-arrow lr-arrow--{{@direction}}" width="16" height="16" viewBox="0 0 16 16" fill="none" aria-hidden="true">
    <path
      fill="currentColor"
      fill-rule="evenodd"
      clip-rule="evenodd"
      d="M7.47 1.97a.75.75 0 0 1 1.06 0l4.5 4.5-1.06 1.06-3.22-3.22V14h-1.5V4.31L4.03 7.53 2.97 6.47z"
    />
  </svg>
</template>;

const isLast = (index: number, items: ItemData[]) => index === items.length - 1;

export default class ListWithInlineButtons extends Component {
  @tracked items: ItemData[] = defaultItems;

  constructor(owner: Owner, args: object) {
    super(owner, args);
    registerDestructor(this, cleanup);
  }

  move = (id: string, direction: 'up' | 'down') => {
    const state = this.items;
    const index = state.findIndex((item) => item.id === id);
    const item = state[index];
    if (!item) return;
    const to = direction === 'up' ? index - 1 : index + 1;
    if (to < 0 || to >= state.length) return;
    const next = [...state];
    next.splice(index, 1);
    next.splice(to, 0, item);
    this.items = next;
    announce(`${item.label} moved to position ${to + 1} of ${state.length}`);
  };

  <template>
    <div>
      <ul class="lr-list">
        {{#each this.items key="id" as |item index|}}
          <li class="lr-list-item" data-testid="lr-item-{{item.id}}">
            <strong class="lr-list-item__label">{{item.label}}</strong>
            <span class="lr-button-group">
              <IconButton
                @label="Move {{item.label}} up"
                title="Move {{item.label}} up"
                aria-disabled={{if (isFirst index) "true"}}
                {{on "click" (fn this.move item.id "up")}}
              ><ArrowIcon @direction="up" /></IconButton>
              <IconButton
                @label="Move {{item.label}} down"
                title="Move {{item.label}} down"
                aria-disabled={{if (isLast index this.items) "true"}}
                {{on "click" (fn this.move item.id "down")}}
              ><ArrowIcon @direction="down" /></IconButton>
            </span>
          </li>
        {{/each}}
      </ul>
    </div>
  </template>
}

const isFirst = (index: number) => index === 0;
