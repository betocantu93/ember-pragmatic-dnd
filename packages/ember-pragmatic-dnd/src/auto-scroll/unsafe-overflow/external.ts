/**
 * Ember binding for `@atlaskit/pragmatic-drag-and-drop-auto-scroll/unsafe-overflow/external`:
 * `<div {{unsafeOverflowAutoScrollForExternal getOverflow=... }}>` is upstream
 * `unsafeOverflowAutoScrollForExternal({ element, ...args })` for the element's lifetime.
 *
 * Requires the optional peer dependency `@atlaskit/pragmatic-drag-and-drop-auto-scroll`.
 */
import { unsafeOverflowAutoScrollForExternal as upstream } from '@atlaskit/pragmatic-drag-and-drop-auto-scroll/unsafe-overflow/external';
import { makeAutoScrollModifier } from '../../-private/auto-scroll.ts';

/** Upstream's `unsafeOverflowAutoScrollForExternal()` args. */
export type UnsafeOverflowAutoScrollForExternalArgs = Parameters<
  typeof upstream
>[0];

export interface UnsafeOverflowAutoScrollForExternalSignature {
  Element: Element;
  Args: { Named: Omit<UnsafeOverflowAutoScrollForExternalArgs, 'element'> };
}

export const unsafeOverflowAutoScrollForExternal =
  /* @__PURE__ */ makeAutoScrollModifier<UnsafeOverflowAutoScrollForExternalSignature>(
    upstream,
  );
