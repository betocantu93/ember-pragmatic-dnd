/**
 * Ember bindings for `@atlaskit/pragmatic-drag-and-drop-auto-scroll/external`.
 *
 * - `<div {{autoScrollForExternal ...args}}>`: upstream `autoScrollForExternal({ element, ...args })` for the
 *   element's lifetime. Args are read live, so changing one never re-registers.
 * - `autoScrollWindowForExternal(this, args)`: upstream `autoScrollWindowForExternal(args)` until `this` is
 *   destroyed.
 *
 * Requires the optional peer dependency `@atlaskit/pragmatic-drag-and-drop-auto-scroll`.
 */
import {
  autoScrollForExternal as upstream,
  autoScrollWindowForExternal as upstreamWindow,
} from '@atlaskit/pragmatic-drag-and-drop-auto-scroll/external';
import {
  makeAutoScrollModifier,
  registerForOwner,
} from '../-private/auto-scroll.ts';

/** Upstream's `autoScrollForExternal()` args. */
export type AutoScrollForExternalArgs = Parameters<typeof upstream>[0];
/** Upstream's `autoScrollWindowForExternal()` args. */
export type AutoScrollWindowForExternalArgs = Parameters<
  typeof upstreamWindow
>[0];

export interface AutoScrollForExternalSignature {
  Element: Element;
  Args: { Named: Omit<AutoScrollForExternalArgs, 'element'> };
}

export const autoScrollForExternal =
  /* @__PURE__ */ makeAutoScrollModifier<AutoScrollForExternalSignature>(
    upstream,
  );

export function autoScrollWindowForExternal(
  owner: object,
  args: AutoScrollWindowForExternalArgs = {},
): void {
  registerForOwner(owner, args, upstreamWindow);
}
