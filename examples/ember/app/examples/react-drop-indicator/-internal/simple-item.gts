/**
 * Port of `react-drop-indicator/examples/constellation/simple-item.tsx`: a bordered item whose
 * drop indicator is drawn relative to a `position: relative` wrapper (so `gap` works with a border).
 *
 * ```gts
 * <Item>
 *   <:content>item A</:content>
 *   <:indicator><DropIndicator @edge="bottom" /></:indicator>
 * </Item>
 * ```
 */
import type { TOC } from '@ember/component/template-only';
import './simple-item.css';

export const Item: TOC<{ Blocks: { content: []; indicator: [] } }> = <template>
  <div class="rdi-simple-item">
    <div class="rdi-simple-item__content">{{yield to="content"}}</div>
    {{yield to="indicator"}}
  </div>
</template>;

export default Item;
