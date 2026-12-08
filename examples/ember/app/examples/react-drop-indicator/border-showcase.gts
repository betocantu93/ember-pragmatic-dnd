/**
 * Port of `react-drop-indicator/examples/constellation/border/border-showcase.tsx`: the border drop
 * indicator in its `default` and `warning` appearances.
 */
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/border';
import type { TOC } from '@ember/component/template-only';
import { Item } from './-internal/simple-item.gts';
import './showcase.css';

export const meta = {
  title: 'Border',
  upstream: 'react-drop-indicator/examples/constellation/border/border-showcase.tsx',
};

const BorderShowcaseExample: TOC<object> = <template>
  <div class="rdi-stack rdi-stack--200">
    <Item>
      <:content>default</:content>
      <:indicator><DropIndicator @appearance="default" /></:indicator>
    </Item>
    <Item>
      <:content>warning</:content>
      <:indicator><DropIndicator @appearance="warning" /></:indicator>
    </Item>
  </div>
</template>;

export default BorderShowcaseExample;
