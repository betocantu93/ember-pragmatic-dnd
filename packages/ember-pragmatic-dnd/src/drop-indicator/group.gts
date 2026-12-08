import { htmlSafe } from '@ember/template';
import type { TOC } from '@ember/component/template-only';
import { token } from './internal/tokens.ts';
import type { Colors } from './types.ts';

const active = [
  `border-radius: ${token('radius.xsmall')};`,
  `outline-offset: ${token('space.075')};`,
  `outline-width: ${token('border.width.selected')};`,
  'outline-style: solid;',
].join(' ');

const colorStyles: Record<Colors, string> = {
  standard: `background-color: ${token('color.background.information')}; outline-color: ${token('color.border.selected')};`,
  dedicated: `background-color: ${token('color.background.droptarget')}; outline-color: ${token('color.border.dropindicator')};`,
};

function style(isActive: boolean, colors: Colors = 'standard') {
  return isActive ? htmlSafe(`${active} ${colorStyles[colors]}`) : undefined;
}

export interface GroupDropIndicatorSignature {
  Element: HTMLDivElement;
  Args: {
    isActive: boolean;
    testId?: string;
    /** Token roles to use. Defaults to `standard`. */
    colors?: Colors;
  };
  Blocks: { default: [] };
}

/**
 * A drop indicator to be used when dragging over a group of items.
 *
 * Upstream forwards a `ref` to its `<div>`; in Ember, put modifiers (e.g.
 * `{{dropTargetForElements}}`) straight on the component: they land on that `<div>`.
 */
export const GroupDropIndicator: TOC<GroupDropIndicatorSignature> = <template>
  <div style={{style @isActive @colors}} data-testid={{@testId}} ...attributes>
    {{yield}}
  </div>
</template>;

export default GroupDropIndicator;
