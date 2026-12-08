/**
 * Port of `react-drop-indicator/examples/constellation/box/box-type.tsx`: the `terminal`,
 * `terminal-no-bleed` and `no-terminal` line types.
 */
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
import type { TOC } from '@ember/component/template-only';
import { Item } from './-internal/simple-item.gts';
import './showcase.css';

export const meta = {
  title: 'Box: type',
  upstream: 'react-drop-indicator/examples/constellation/box/box-type.tsx',
};

const TypeExample: TOC<object> = <template>
  <div class="rdi-column">
    <Item>
      <:content>terminal (default)</:content>
      <:indicator><DropIndicator @type="terminal" @edge="bottom" /></:indicator>
    </Item>
    <Item>
      <:content>terminal-no-bleed</:content>
      <:indicator><DropIndicator @type="terminal-no-bleed" @edge="bottom" /></:indicator>
    </Item>
    <Item>
      <:content>no-terminal</:content>
      <:indicator><DropIndicator @type="no-terminal" @edge="bottom" /></:indicator>
    </Item>
  </div>
</template>;

export default TypeExample;
