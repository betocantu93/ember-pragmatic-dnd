import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import { ensureStyleSheet } from '../-private/style-sheet.ts';
import type {
  DragHandleButtonAppearance,
  DragHandleButtonArgs,
} from './types.ts';

/*
 * Port of `drag-handle-button-base.tsx` (@atlaskit/pragmatic-drag-and-drop-react-accessibility).
 * Emotion styles and `@atlaskit/focus-ring` become one injected stylesheet keyed by data
 * attributes; tokens carry their atlassian-light values as fallbacks.
 */
const css = `
[data-pdnd-drag-handle-button] {
  color: var(--ds-text, #292A2E);
  border-radius: var(--ds-radius-small, 0.25rem);
  padding: 0;
  width: max-content;
  border: none;
  cursor: grab;
  display: flex;
  font: inherit;
}
[data-pdnd-drag-handle-button]:focus { outline: none; }
[data-pdnd-drag-handle-button]:focus-visible {
  outline: var(--ds-border-width-focused, 2px) solid var(--ds-border-focused, #4688EC);
  outline-offset: var(--ds-space-025, 2px);
}
[data-pdnd-drag-handle-button="default"] { background-color: var(--ds-background-neutral, #0515240F); }
[data-pdnd-drag-handle-button="default"]:hover { background-color: var(--ds-background-neutral-hovered, #0B120E24); }
[data-pdnd-drag-handle-button="default"]:active { background-color: var(--ds-background-neutral-pressed, #080F214A); }
[data-pdnd-drag-handle-button="subtle"] { background-color: var(--ds-background-neutral-subtle, #00000000); }
[data-pdnd-drag-handle-button="subtle"]:hover { background-color: var(--ds-background-neutral-subtle-hovered, #0515240F); }
[data-pdnd-drag-handle-button="subtle"]:active { background-color: var(--ds-background-neutral-subtle-pressed, #0B120E24); }
[data-pdnd-drag-handle-button="selected"] {
  background-color: var(--ds-background-selected, #E9F2FE);
  color: var(--ds-text-selected, #1868DB);
}
[data-pdnd-drag-handle-icon], [data-pdnd-drag-handle-small] { display: inline-flex; flex-shrink: 0; }
[data-pdnd-drag-handle-icon] svg { fill: currentColor; overflow: hidden; pointer-events: none; }
`;

/** As `@atlaskit/ds-lib/is-safari`, which upstream's public package cannot use either. */
function isSafari(): boolean {
  const userAgent =
    typeof navigator === 'undefined' ? '' : navigator.userAgent.toLowerCase();
  return userAgent.includes('safari') && !userAgent.includes('chrome');
}

export interface DragHandleButtonBaseSignature {
  Element: HTMLButtonElement;
  Args: Omit<DragHandleButtonArgs, 'label'>;
  Blocks: { default: [] };
}

/**
 * A button with pre-configured styling to look like a drag handle.
 *
 * This component uses a native button because `@atlaskit/button` cancels `mousedown` events,
 * which prevents dragging.
 */
export default class DragHandleButtonBase extends Component<DragHandleButtonBaseSignature> {
  constructor(owner: Owner, args: DragHandleButtonBaseSignature['Args']) {
    super(owner, args);
    ensureStyleSheet('drag-handle-button', css);
  }

  get appearance(): DragHandleButtonAppearance {
    return this.args.isSelected
      ? 'selected'
      : (this.args.appearance ?? 'default');
  }

  // Safari does not focus a button on a click. As in `Pressable`, a `tabIndex` lets the click
  // focus the handle, as in Chrome.
  get tabIndex(): number | undefined {
    return isSafari() ? 0 : undefined;
  }

  <template>
    <button
      type={{if @type @type "button"}}
      data-pdnd-drag-handle-button={{this.appearance}}
      data-testid={{@testId}}
      tabindex={{this.tabIndex}}
      ...attributes
    >{{yield}}</button>
  </template>
}
