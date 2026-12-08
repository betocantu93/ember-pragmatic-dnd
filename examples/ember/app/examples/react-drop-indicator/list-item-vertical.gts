/**
 * Port of `react-drop-indicator/examples/constellation/list-item/list-item-vertical.tsx`: the list item
 * drop indicator for each operation (`reorder-before`, `combine`, `reorder-after`), vertical axis.
 */
import { DropIndicator, type Instruction } from 'ember-pragmatic-dnd/drop-indicator/list-item';
import type { TOC } from '@ember/component/template-only';
import { Code } from '#app/lib/ui/code.gts';
import { Item } from './-internal/simple-item.gts';
import './showcase.css';

export const meta = {
  title: 'List item: vertical',
  upstream: 'react-drop-indicator/examples/constellation/list-item/list-item-vertical.tsx',
};

const instructions: Instruction[] = (['reorder-before', 'combine', 'reorder-after'] as const).map(
  (operation) => ({ operation, axis: 'vertical', blocked: false }),
);

const ListItemVerticalExample: TOC<object> = <template>
  <div class="rdi-stack">
    {{#each instructions as |instruction|}}
      <Item>
        <:content>Operation: <Code>{{instruction.operation}}</Code></:content>
        <:indicator><DropIndicator @instruction={{instruction}} /></:indicator>
      </Item>
    {{/each}}
  </div>
</template>;

export default ListItemVerticalExample;
