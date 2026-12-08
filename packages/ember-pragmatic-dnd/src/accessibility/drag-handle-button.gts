import type { TOC } from '@ember/component/template-only';
import DragHandleButtonBase from './-base.gts';
import DragHandleVerticalIcon from './-icon.gts';
import type { DragHandleButtonArgs } from './types.ts';

export type {
  DragHandleButtonAppearance,
  DragHandleButtonArgs,
} from './types.ts';

export interface DragHandleButtonSignature {
  Element: HTMLButtonElement;
  Args: DragHandleButtonArgs;
}

/**
 * A button with pre-configured styling to look like a drag handle.
 *
 * Port of `DragHandleButton` from `@atlaskit/pragmatic-drag-and-drop-react-accessibility`.
 * Upstream forwards a `ref` and spreads button props; in Ember, attributes and modifiers (e.g.
 * `{{draggable}}`, `{{on "click"}}`) go straight on the component and land on the `<button>`.
 */
export const DragHandleButton: TOC<DragHandleButtonSignature> = <template>
  <DragHandleButtonBase
    @appearance={{@appearance}}
    @isSelected={{@isSelected}}
    @testId={{@testId}}
    @type={{@type}}
    ...attributes
  >
    <DragHandleVerticalIcon
      @spacing="spacious"
      @label={{@label}}
      @size="small"
    />
  </DragHandleButtonBase>
</template>;

export default DragHandleButton;
