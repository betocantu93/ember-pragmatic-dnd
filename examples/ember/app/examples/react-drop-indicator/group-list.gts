/**
 * Port of `react-drop-indicator/examples/constellation/group/group-list.tsx`: an active group drop
 * indicator wrapping a list of items.
 */
import { GroupDropIndicator } from 'ember-pragmatic-dnd/drop-indicator/group';
import type { TOC } from '@ember/component/template-only';
import './showcase.css';

export const meta = {
  title: 'Group',
  upstream: 'react-drop-indicator/examples/constellation/group/group-list.tsx',
};

const items = ['item A', 'item B', 'item C', 'item C'];

const GroupExample: TOC<object> = <template>
  <GroupDropIndicator @isActive={{true}}>
    <div class="rdi-padded">
      {{#each items as |content|}}
        <div class="rdi-padded">{{content}}</div>
      {{/each}}
    </div>
  </GroupDropIndicator>
</template>;

export default GroupExample;
