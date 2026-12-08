/**
 * Ember bindings for `@atlaskit/pragmatic-drag-and-drop-auto-scroll/text-selection`.
 *
 * - `<div {{autoScrollForTextSelection ...args}}>`: upstream `autoScrollForTextSelection({ element, ...args })` for the
 *   element's lifetime. Args are read live, so changing one never re-registers.
 * - `autoScrollWindowForTextSelection(this, args)`: upstream `autoScrollWindowForTextSelection(args)` until `this` is
 *   destroyed.
 *
 * Requires the optional peer dependency `@atlaskit/pragmatic-drag-and-drop-auto-scroll`.
 */
import {
  autoScrollForTextSelection as upstream,
  autoScrollWindowForTextSelection as upstreamWindow,
} from '@atlaskit/pragmatic-drag-and-drop-auto-scroll/text-selection';
import {
  makeAutoScrollModifier,
  registerForOwner,
} from '../-private/auto-scroll.ts';

/** Upstream's `autoScrollForTextSelection()` args. */
export type AutoScrollForTextSelectionArgs = Parameters<typeof upstream>[0];
/** Upstream's `autoScrollWindowForTextSelection()` args. */
export type AutoScrollWindowForTextSelectionArgs = Parameters<
  typeof upstreamWindow
>[0];

export interface AutoScrollForTextSelectionSignature {
  Element: Element;
  Args: { Named: Omit<AutoScrollForTextSelectionArgs, 'element'> };
}

export const autoScrollForTextSelection =
  /* @__PURE__ */ makeAutoScrollModifier<AutoScrollForTextSelectionSignature>(
    upstream,
  );

export function autoScrollWindowForTextSelection(
  owner: object,
  args: AutoScrollWindowForTextSelectionArgs = {},
): void {
  registerForOwner(owner, args, upstreamWindow);
}
