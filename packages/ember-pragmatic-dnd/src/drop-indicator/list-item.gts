import type { TOC } from '@ember/component/template-only';
import type { Instruction } from '@atlaskit/pragmatic-drag-and-drop-hitbox/list-item';
import { DropIndicator as Border } from './border.gts';
import { DropIndicator as Line } from './box.gts';
import type { DropIndicatorSignature as LineSignature } from './box.gts';
import type { Colors } from './types.ts';

// exporting the type for consumption ease
export type {
  Instruction,
  Operation,
} from '@atlaskit/pragmatic-drag-and-drop-hitbox/list-item';

const axisLookup = {
  vertical: { start: 'top', end: 'bottom' },
  horizontal: { start: 'left', end: 'right' },
} as const;

export interface DropIndicatorSignature {
  Args: {
    instruction: Instruction;
    /** Token roles to use. Defaults to `standard`. */
    colors?: Colors;
    lineGap?: LineSignature['Args']['gap'];
    lineType?: LineSignature['Args']['type'];
  };
}

const appearance = (instruction: Instruction) =>
  instruction.blocked ? 'warning' : 'default';
const isOperation = (
  instruction: Instruction,
  operation: Instruction['operation'],
) => instruction.operation === operation;
const start = (instruction: Instruction) => axisLookup[instruction.axis].start;
const end = (instruction: Instruction) => axisLookup[instruction.axis].end;

/** Draws a `list-item` hitbox instruction: a line before or after the item, or a border to combine. */
export const DropIndicator: TOC<DropIndicatorSignature> = <template>
  {{#if (isOperation @instruction "combine")}}
    <Border @appearance={{appearance @instruction}} @colors={{@colors}} />
  {{else if (isOperation @instruction "reorder-before")}}
    <Line
      @edge={{start @instruction}}
      @appearance={{appearance @instruction}}
      @colors={{@colors}}
      @gap={{@lineGap}}
      @type={{@lineType}}
    />
  {{else if (isOperation @instruction "reorder-after")}}
    <Line
      @edge={{end @instruction}}
      @appearance={{appearance @instruction}}
      @colors={{@colors}}
      @gap={{@lineGap}}
      @type={{@lineType}}
    />
  {{/if}}
</template>;

export default DropIndicator;
