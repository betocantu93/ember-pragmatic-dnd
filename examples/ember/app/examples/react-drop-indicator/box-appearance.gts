/**
 * Port of `react-drop-indicator/examples/constellation/box/box-appearance.tsx`: the `default` and
 * `warning` appearances of the box drop indicator.
 */
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
import type { TOC } from '@ember/component/template-only';
import { Item } from './-internal/simple-item.gts';
import './showcase.css';

export const meta = {
  title: 'Box: appearance',
  upstream: 'react-drop-indicator/examples/constellation/box/box-appearance.tsx',
};

const AppearanceExample: TOC<object> = <template>
  <div class="rdi-column">
    <Item>
      <:content>default</:content>
      <:indicator><DropIndicator @type="terminal" @edge="top" @appearance="default" /></:indicator>
    </Item>
    <Item>
      <:content>warning</:content>
      <:indicator><DropIndicator @type="terminal" @edge="top" @appearance="warning" /></:indicator>
    </Item>
  </div>
</template>;

export default AppearanceExample;
