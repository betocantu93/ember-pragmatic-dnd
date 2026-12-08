/**
 * Port of `react-drop-indicator/examples/constellation/tree-item.tsx`: the tree item drop indicator
 * for every tree instruction, and the same instructions blocked.
 */
import { htmlSafe } from '@ember/template';
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/tree-item';
import type { Instruction } from '@atlaskit/pragmatic-drag-and-drop-hitbox/tree-item';
import type { TOC } from '@ember/component/template-only';
import './tree-item.css';

export const meta = {
  title: 'Tree item',
  upstream: 'react-drop-indicator/examples/constellation/tree-item.tsx',
};

const data = { currentLevel: 2, indentPerLevel: 20 };

const instructions: Instruction[] = [
  { type: 'reorder-above', ...data },
  { type: 'reorder-below', ...data },
  { type: 'make-child', ...data },
  { type: 'reparent', ...data, desiredLevel: 1 },
  { type: 'reparent', ...data, desiredLevel: 0 },
];

const blocked = instructions.map((instruction): Instruction => {
  if (instruction.type === 'instruction-blocked') return instruction;
  return { type: 'instruction-blocked', desired: instruction };
});

const all: Instruction[] = [...instructions, ...blocked];

function getLabel(instruction: Instruction): string {
  if (instruction.type === 'instruction-blocked') {
    return `[Blocked] ${getLabel(instruction.desired)}`;
  }
  if (instruction.type === 'reparent') {
    return `reparent (lvl${instruction.currentLevel} → lvl${instruction.desiredLevel})`;
  }
  return instruction.type;
}

const indentStyle = htmlSafe(`--horizontal-indent: ${data.indentPerLevel * data.currentLevel}px`);

const TreeItem: TOC<{ Args: { instruction: Instruction } }> = <template>
  <div class="rdi-tree-item" style={{indentStyle}}>
    <span>Instruction: </span>
    <code><small>{{getLabel @instruction}}</small></code>
    <DropIndicator @instruction={{@instruction}} />
  </div>
</template>;

const TreeItemExample: TOC<object> = <template>
  <div class="rdi-layout" data-testid="layout--appearance">
    <div class="rdi-tree-items">
      {{#each all as |instruction|}}
        <TreeItem @instruction={{instruction}} />
      {{/each}}
    </div>
  </div>
</template>;

export default TreeItemExample;
