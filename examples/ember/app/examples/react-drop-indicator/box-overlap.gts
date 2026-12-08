/**
 * Port of `react-drop-indicator/examples/constellation/box/box-overlap.tsx`: with `gap`, the
 * bottom edge of one item and the top edge of the next are drawn in the same place.
 */
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
import type { TOC } from '@ember/component/template-only';
import { Code } from '#app/lib/ui/code.gts';
import { Item } from './-internal/simple-item.gts';
import './showcase.css';

export const meta = {
  title: 'Box: overlap',
  upstream: 'react-drop-indicator/examples/constellation/box/box-overlap.tsx',
};

// `@atlaskit/icon/core/arrow-left`
const ArrowLeftIcon: TOC<object> = <template>
  <svg viewBox="0 0 16 16" fill="none" aria-hidden="true">
    <path
      fill="currentColor"
      fill-rule="evenodd"
      d="M7.03 2.97a.75.75 0 0 1 0 1.06L3.81 7.25H14v1.5H3.81l3.22 3.22-1.06 1.06-4.5-4.5a.75.75 0 0 1 0-1.06l4.5-4.5a.75.75 0 0 1 1.06 0"
      clip-rule="evenodd"
    />
  </svg>
</template>;

const OverlapExample: TOC<object> = <template>
  <div class="rdi-overlap">
    <div class="rdi-overlap__list">
      <Item>
        <:content><span class="rdi-text">item A (<Code>edge: bottom</Code>)</span></:content>
        <:indicator><DropIndicator @type="terminal" @edge="bottom" @gap="var(--ds-space-200)" /></:indicator>
      </Item>
      <Item>
        <:content><span class="rdi-text">item B (<Code>edge: top</Code>)</span></:content>
        <:indicator><DropIndicator @type="terminal" @edge="top" @gap="var(--ds-space-200)" /></:indicator>
      </Item>
    </div>
    <div>
      <div class="rdi-overlap__note">
        <div class="rdi-app-tile"><ArrowLeftIcon /></div>
        <span class="rdi-text">
          The
          <Code>bottom</Code>
          edge for
          <em>item A</em>
          is rendered in the same visual position as the<Code>top</Code>
          edge for
          <em>item B</em>.
        </span>
      </div>
    </div>
  </div>
</template>;

export default OverlapExample;
