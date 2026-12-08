/**
 * Port of `react-drop-indicator/examples/colors.vr.ap.tsx`: every drop indicator with the
 * `standard` and the `dedicated` color schemes side by side.
 */
import { DropIndicator as Border } from 'ember-pragmatic-dnd/drop-indicator/border';
import { DropIndicator as Box } from 'ember-pragmatic-dnd/drop-indicator/box';
import { GroupDropIndicator } from 'ember-pragmatic-dnd/drop-indicator/group';
import { DropIndicator as ListItem } from 'ember-pragmatic-dnd/drop-indicator/list-item';
import { DropIndicator as TreeItem } from 'ember-pragmatic-dnd/drop-indicator/tree-item';
import type { Colors } from 'ember-pragmatic-dnd/drop-indicator/types';
import type { TOC } from '@ember/component/template-only';
import './colors.css';

export const meta = { title: 'Colors', upstream: 'react-drop-indicator/examples/colors.vr.ap.tsx' };

const blockedCombine = { operation: 'combine', axis: 'vertical', blocked: true } as const;
const treeReorderBelow = { type: 'reorder-below', currentLevel: 1, indentPerLevel: 16 } as const;

const Indicators: TOC<{ Args: { colors: Colors } }> = <template>
  <div class="rdi-colors__column">
    <strong>{{@colors}}</strong>
    <div class="rdi-colors__target">
      Insertion line and terminal
      <Box @colors={{@colors}} @edge="bottom" />
    </div>
    <div class="rdi-colors__target">
      Blocked insertion
      <Box @colors={{@colors}} @edge="bottom" @appearance="warning" />
    </div>
    <div class="rdi-colors__target">
      Accepting outline
      <Border @colors={{@colors}} />
    </div>
    <div class="rdi-colors__target">
      Blocked list combine
      <ListItem @colors={{@colors}} @instruction={{blockedCombine}} />
    </div>
    <div class="rdi-colors__target">
      Tree insertion
      <TreeItem @colors={{@colors}} @instruction={{treeReorderBelow}} />
    </div>
    <GroupDropIndicator @colors={{@colors}} @isActive={{true}}>
      <div class="rdi-colors__target">
        Insertion over an active destination
        <Box @colors={{@colors}} @edge="bottom" />
      </div>
    </GroupDropIndicator>
    <GroupDropIndicator @colors={{@colors}} @isActive={{false}}>
      <div class="rdi-colors__target">Inactive group</div>
    </GroupDropIndicator>
  </div>
</template>;

const ColorsExample: TOC<object> = <template>
  <div class="rdi-colors">
    <Indicators @colors="standard" />
    <Indicators @colors="dedicated" />
  </div>
</template>;

export default ColorsExample;
