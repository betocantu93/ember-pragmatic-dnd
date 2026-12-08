/**
 * Ember bindings for `@atlaskit/pragmatic-drag-and-drop-auto-scroll/element`.
 *
 * - `<div {{autoScrollForElements ...args}}>`: upstream `autoScrollForElements({ element, ...args })` for the
 *   element's lifetime. Args are read live, so changing one never re-registers.
 * - `autoScrollWindowForElements(this, args)`: upstream `autoScrollWindowForElements(args)` until `this` is
 *   destroyed.
 *
 * Requires the optional peer dependency `@atlaskit/pragmatic-drag-and-drop-auto-scroll`.
 */
import {
  autoScrollForElements as upstream,
  autoScrollWindowForElements as upstreamWindow,
} from '@atlaskit/pragmatic-drag-and-drop-auto-scroll/element';
import {
  makeAutoScrollModifier,
  registerForOwner,
} from '../-private/auto-scroll.ts';

/** Upstream's `autoScrollForElements()` args. */
export type AutoScrollForElementsArgs = Parameters<typeof upstream>[0];
/** Upstream's `autoScrollWindowForElements()` args. */
export type AutoScrollWindowForElementsArgs = Parameters<
  typeof upstreamWindow
>[0];

export interface AutoScrollForElementsSignature {
  Element: Element;
  Args: { Named: Omit<AutoScrollForElementsArgs, 'element'> };
}

export const autoScrollForElements =
  /* @__PURE__ */ makeAutoScrollModifier<AutoScrollForElementsSignature>(
    upstream,
  );

export function autoScrollWindowForElements(
  owner: object,
  args: AutoScrollWindowForElementsArgs = {},
): void {
  registerForOwner(owner, args, upstreamWindow);
}
