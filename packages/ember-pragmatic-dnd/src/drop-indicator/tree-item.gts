import type { TOC } from '@ember/component/template-only';
import type { Instruction } from '@atlaskit/pragmatic-drag-and-drop-hitbox/tree-item';
import { DropIndicator as Border } from './border.gts';
import { DropIndicator as Line } from './box.gts';
import type { Colors } from './types.ts';

export interface DropIndicatorSignature {
  Args: {
    instruction: Instruction;
    /** Token roles to use. Defaults to `standard`. */
    colors?: Colors;
  };
}

type Unblocked = Exclude<Instruction, { type: 'instruction-blocked' }>;

/** The instruction to draw (the desired one, when blocked) and how to color it. */
function resolve(instruction: Instruction): {
  instruction: Unblocked;
  appearance: 'default' | 'warning';
  indent: string;
  reparentIndent: string;
} {
  const isBlocked = instruction.type === 'instruction-blocked';
  const inner =
    instruction.type === 'instruction-blocked'
      ? instruction.desired
      : instruction;
  return {
    instruction: inner,
    appearance: isBlocked ? 'warning' : 'default',
    indent: `${inner.currentLevel * inner.indentPerLevel}px`,
    reparentIndent:
      inner.type === 'reparent'
        ? `${inner.desiredLevel * inner.indentPerLevel}px`
        : '0px',
  };
}

const is = (instruction: Unblocked, type: Unblocked['type']) =>
  instruction.type === type;

/** Draws a `tree-item` hitbox instruction (reorder above/below, make child, reparent). */
export const DropIndicator: TOC<DropIndicatorSignature> = <template>
  {{#let (resolve @instruction) as |r|}}
    {{#if (is r.instruction "reorder-above")}}
      <Line
        @edge="top"
        @appearance={{r.appearance}}
        @colors={{@colors}}
        @indent={{r.indent}}
      />
    {{else if (is r.instruction "reorder-below")}}
      <Line
        @edge="bottom"
        @appearance={{r.appearance}}
        @colors={{@colors}}
        @indent={{r.indent}}
      />
    {{else if (is r.instruction "make-child")}}
      <Border
        @appearance={{r.appearance}}
        @colors={{@colors}}
        @indent={{r.indent}}
      />
    {{else if (is r.instruction "reparent")}}
      <Line
        @edge="bottom"
        @appearance={{r.appearance}}
        @colors={{@colors}}
        @indent={{r.reparentIndent}}
      />
    {{/if}}
  {{/let}}
</template>;

export default DropIndicator;
