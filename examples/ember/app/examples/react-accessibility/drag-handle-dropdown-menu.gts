/**
 * Port of `react-accessibility/examples/drag-handle-dropdown-menu.tsx`: a `DragHandleButton` that
 * is also the trigger of a dropdown menu (the accessible alternative to dragging).
 */
import type { TOC } from '@ember/component/template-only';
import { DragHandleButton } from 'ember-pragmatic-dnd/accessibility/drag-handle-button';
import DropdownMenu from '#app/lib/ui/dropdown-menu.gts';

export const meta = {
  title: 'Drag handle dropdown menu',
  upstream: 'react-accessibility/examples/drag-handle-dropdown-menu.tsx',
};

// Upstream keeps a ref to the handle (to use as `dragHandle` for `draggable()`): in Ember, a
// `{{draggable dragHandle=...}}` would read it from a modifier on the same element.
const DragHandleDropdownMenuExample: TOC<object> = <template>
  <DropdownMenu as |dd|>
    <DragHandleButton @label="Reorder" {{dd.trigger}} />
    <dd.Menu>
      <div role="group">
        <dd.Item>Move up</dd.Item>
        <dd.Item>Move down</dd.Item>
      </div>
    </dd.Menu>
  </DropdownMenu>
</template>;

export default DragHandleDropdownMenuExample;
