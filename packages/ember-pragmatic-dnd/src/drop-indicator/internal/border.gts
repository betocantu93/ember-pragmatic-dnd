import { htmlSafe } from '@ember/template';
import type { TOC } from '@ember/component/template-only';
import type { CSSColor, CSSSize } from '../types.ts';
import { presetStrokeColors, presetStrokeWidth } from '../presets.ts';

const styles = [
  // To make things a bit clearer we are making the box that the indicator in as
  // big as the whole tree item
  'position: absolute;',
  'inset-block-start: 0;',
  'inset-block-end: 0;',
  'inset-inline-end: 0;',
  'inset-inline-start: var(--indent);',
  // We don't want to cause any additional 'dragenter' events
  'pointer-events: none;',
  'border: var(--stroke-width) solid var(--stroke-color);',
  'border-radius: var(--border-radius);',
].join(' ');

export interface BorderSignature {
  Args: {
    strokeColor?: CSSColor;
    borderRadius?: CSSSize;
    strokeWidth?: CSSSize;
    indent?: string;
  };
}

function style(
  strokeColor: CSSColor = presetStrokeColors.default,
  strokeWidth: CSSSize = presetStrokeWidth,
  // TODO (upstream): update to radius.small (4px) token
  borderRadius: CSSSize = '3px',
  indent: string = '0px',
) {
  return htmlSafe(
    `--stroke-color: ${strokeColor}; --stroke-width: ${strokeWidth}; --border-radius: ${borderRadius}; --indent: ${indent}; ${styles}`,
  );
}

const Border: TOC<BorderSignature> = <template>
  <div
    style={{style @strokeColor @strokeWidth @borderRadius @indent}}
    data-drop-indicator="border"
  ></div>
</template>;

export default Border;
