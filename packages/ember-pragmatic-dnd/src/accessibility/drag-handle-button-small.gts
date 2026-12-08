import type { TOC } from '@ember/component/template-only';
import DragHandleButtonBase from './-base.gts';
import DragHandleVerticalIcon from './-icon.gts';
import type { DragHandleButtonArgs } from './types.ts';

export interface DragHandleButtonSmallSignature {
  Element: HTMLButtonElement;
  Args: DragHandleButtonArgs;
}

/**
 * A button with pre-configured styling to look like a drag handle.
 *
 * @deprecated Please use `DragHandleButton` (as upstream: the tiny icon and its 8x16 hitbox are
 * below the 24x24 minimum target size).
 */
export const DragHandleButtonSmall: TOC<DragHandleButtonSmallSignature> =
  <template>
    <DragHandleButtonBase
      @appearance={{@appearance}}
      @isSelected={{@isSelected}}
      @testId={{@testId}}
      @type={{@type}}
      ...attributes
    >
      <span data-pdnd-drag-handle-small>
        {{! Relying on currentColor for color }}
        <DragHandleVerticalIcon @label={{@label}} @size="small" />
      </span>
    </DragHandleButtonBase>
  </template>;

export default DragHandleButtonSmall;
