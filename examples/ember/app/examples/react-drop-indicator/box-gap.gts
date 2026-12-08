/**
 * Port of `react-drop-indicator/examples/constellation/box/box-gap.tsx`: with `gap`, the line is
 * drawn in the middle of the space between two items.
 */
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
import type { TOC } from '@ember/component/template-only';
import { Code } from '#app/lib/ui/code.gts';
import { Item } from './-internal/simple-item.gts';
import './showcase.css';

export const meta = {
  title: 'Box: gap',
  upstream: 'react-drop-indicator/examples/constellation/box/box-gap.tsx',
};

const GapExample: TOC<object> = <template>
  <div class="rdi-stack rdi-stack--400">
    <div class="rdi-stack rdi-stack--100">
      <h2 class="rdi-heading-small">Vertical list</h2>
      <p class="rdi-text">Gap: <Code>token('space.200')</Code></p>
      <div class="rdi-column">
        <Item>
          <:content>item A</:content>
          <:indicator><DropIndicator @type="terminal" @edge="bottom" @gap="var(--ds-space-200)" /></:indicator>
        </Item>
        <Item>
          <:content>item B</:content>
          <:indicator><DropIndicator @type="terminal" @edge="bottom" @gap="var(--ds-space-200)" /></:indicator>
        </Item>
        <Item>
          <:content>item C</:content>
          <:indicator></:indicator>
        </Item>
      </div>
    </div>
    <div class="rdi-stack rdi-stack--100">
      <h2 class="rdi-heading-small">Horizontal list</h2>
      <p class="rdi-text">Gap: <Code>token('space.400')</Code></p>
      <div class="rdi-row">
        <Item>
          <:content>item A</:content>
          <:indicator><DropIndicator @type="terminal" @edge="right" @gap="var(--ds-space-400)" /></:indicator>
        </Item>
        <Item>
          <:content>item B</:content>
          <:indicator><DropIndicator @type="terminal" @edge="right" @gap="var(--ds-space-400)" /></:indicator>
        </Item>
        <Item>
          <:content>item C</:content>
          <:indicator></:indicator>
        </Item>
      </div>
    </div>
  </div>
</template>;

export default GapExample;
