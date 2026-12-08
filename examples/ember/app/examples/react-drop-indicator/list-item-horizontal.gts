/**
 * Port of `react-drop-indicator/examples/constellation/list-item/list-item-horizontal.tsx`: the list item
 * drop indicator for each operation (`reorder-before`, `combine`, `reorder-after`), horizontal axis.
 */
import { DropIndicator, type Instruction } from 'ember-pragmatic-dnd/drop-indicator/list-item';
import type { TOC } from '@ember/component/template-only';
import { Code } from '#app/lib/ui/code.gts';
import { Item } from './-internal/simple-item.gts';
import './showcase.css';

export const meta = {
  title: 'List item: horizontal',
  upstream: 'react-drop-indicator/examples/constellation/list-item/list-item-horizontal.tsx',
};

const instructions: Instruction[] = (['reorder-before', 'combine', 'reorder-after'] as const).map(
  (operation) => ({ operation, axis: 'horizontal', blocked: false }),
);

const ListItemHorizontalExample: TOC<object> = <template>
  <div class="rdi-inline">
    {{#each instructions as |instruction|}}
      <Item>
        <:content>Operation: <Code>{{instruction.operation}}</Code></:content>
        <:indicator><DropIndicator @instruction={{instruction}} /></:indicator>
      </Item>
    {{/each}}
  </div>
</template>;

export default ListItemHorizontalExample;
