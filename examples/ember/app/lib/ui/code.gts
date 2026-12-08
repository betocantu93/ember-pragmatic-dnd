/**
 * Stand-in for `@atlaskit/code` (`<Code>`): inline code, styled with ADS tokens.
 */
import type { TOC } from '@ember/component/template-only';
import './code.css';

export const Code: TOC<{ Element: HTMLElement; Blocks: { default: [] } }> = <template>
  <code class="ex-code" ...attributes>{{yield}}</code>
</template>;

export default Code;
