import { htmlSafe } from '@ember/template';
import type { TOC } from '@ember/component/template-only';

const spaciousStyle = htmlSafe('padding: var(--ds-space-050, 4px)');

/*
 * `@atlaskit/icon/core/drag-handle-vertical` (new icon component): a 16x16 glyph. `size="small"`
 * draws it at 12px; `spacing="spacious"` pads it to a 24px square. With a label the icon is the
 * button's accessible name (`role="img"` + `aria-label`), as upstream.
 */
const DragHandleVerticalIcon: TOC<{
  Args: {
    label: string;
    size?: 'small' | 'medium';
    spacing?: 'none' | 'spacious';
  };
}> = <template>
  <span
    data-pdnd-drag-handle-icon
    role={{if @label "img"}}
    aria-label={{if @label @label}}
    aria-hidden={{if @label undefined "true"}}
    style={{if (eqSpacious @spacing) spaciousStyle}}
  ><svg
      width={{if (eqSmall @size) "12" "16"}}
      height={{if (eqSmall @size) "12" "16"}}
      viewBox="0 0 16 16"
      role="presentation"
    ><path
        fill="currentcolor"
        d="M7 2.75a1.75 1.75 0 1 1-3.5 0 1.75 1.75 0 0 1 3.5 0m5.5 0a1.75 1.75 0 1 1-3.5 0 1.75 1.75 0 0 1 3.5 0M7 8a1.75 1.75 0 1 1-3.5 0A1.75 1.75 0 0 1 7 8m5.5 0A1.75 1.75 0 1 1 9 8a1.75 1.75 0 0 1 3.5 0M7 13.25a1.75 1.75 0 1 1-3.5 0 1.75 1.75 0 0 1 3.5 0m5.5 0a1.75 1.75 0 1 1-3.5 0 1.75 1.75 0 0 1 3.5 0"
      /></svg></span>
</template>;

function eqSmall(size?: string) {
  return size === 'small';
}

function eqSpacious(spacing?: string) {
  return spacing === 'spacious';
}

export default DragHandleVerticalIcon;
