import type { TOC } from '@ember/component/template-only';
import Line, { type LineType } from './internal/line.gts';
import { getStrokeColor } from './internal/get-stroke-color.ts';
import type { Appearance, Colors, CSSSize, Edge } from './types.ts';

export interface DropIndicatorSignature {
  Args: {
    /**
     * The `edge` to draw a drop indicator on.
     *
     * `edge` is required as for the best possible performance outcome you should only render this
     * component when it needs to do something:
     * `{{#if this.closestEdge}}<DropIndicator @edge={{this.closestEdge}} />{{/if}}`
     */
    edge: Edge;
    /**
     * `gap` allows you to position the drop indicator further away from the drop target. `gap`
     * should be the distance between your drop targets: the indicator is drawn halfway between
     * them (offset by half of the `gap`). A valid CSS size, e.g. `"8px"` or `"var(--gap)"`.
     */
    gap?: CSSSize;
    /** This will control what color the indicator is set to */
    appearance?: Appearance;
    /** Token roles to use. Defaults to `standard`. */
    colors?: Colors;
    /**
     * Which style of indicator should be used:
     *
     * - `"terminal"`: a terminal (circle with a hole in it) at the start of the line; half of it
     *   "bleeds out" of the containing element
     * - `"terminal-no-bleed"`: the terminal stays inside the containing element (useful inside
     *   scroll containers with no padding)
     * - `"no-terminal"`: a full width line with no terminal
     */
    type?: LineType;
    /**
     * Additional indentation on the main axis of the line. A valid CSS size, e.g. `"20px"`.
     */
    indent?: CSSSize;
  };
}

function stroke(
  appearance: Appearance = 'default',
  colors: Colors = 'standard',
) {
  return getStrokeColor(appearance, colors);
}

/**
 * __Drop indicator__
 *
 * A drop indicator is used to communicate the intended resting place of the draggable item. The
 * orientation of the drop indicator should always match the direction of the content flow.
 *
 * Render it inside the drop target, which needs `position: relative`.
 */
export const DropIndicator: TOC<DropIndicatorSignature> = <template>
  <Line
    @edge={{@edge}}
    @gap={{@gap}}
    @strokeColor={{stroke @appearance @colors}}
    @type={{@type}}
    @indent={{@indent}}
  />
</template>;

export default DropIndicator;
