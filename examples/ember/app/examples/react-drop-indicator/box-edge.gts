/**
 * Port of `react-drop-indicator/examples/constellation/box/box-edge.tsx`: the box drop indicator
 * drawn on each `Edge`.
 */
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
import type { TOC } from '@ember/component/template-only';
import { Item } from './-internal/simple-item.gts';
import './showcase.css';

export const meta = {
  title: 'Box: edge',
  upstream: 'react-drop-indicator/examples/constellation/box/box-edge.tsx',
};

const edges = ['top', 'right', 'bottom', 'left'] as const;

const EdgeExample: TOC<object> = <template>
  <div class="rdi-edge-grid">
    {{#each edges as |edge|}}
      <Item>
        <:content>{{edge}}</:content>
        <:indicator><DropIndicator @type="terminal" @edge={{edge}} /></:indicator>
      </Item>
    {{/each}}
  </div>
</template>;

export default EdgeExample;
