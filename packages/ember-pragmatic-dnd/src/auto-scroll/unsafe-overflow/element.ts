/**
 * Ember binding for `@atlaskit/pragmatic-drag-and-drop-auto-scroll/unsafe-overflow/element`:
 * `<div {{unsafeOverflowAutoScrollForElements getOverflow=... }}>` is upstream
 * `unsafeOverflowAutoScrollForElements({ element, ...args })` for the element's lifetime.
 *
 * Requires the optional peer dependency `@atlaskit/pragmatic-drag-and-drop-auto-scroll`.
 */
import { unsafeOverflowAutoScrollForElements as upstream } from '@atlaskit/pragmatic-drag-and-drop-auto-scroll/unsafe-overflow/element';
import { makeAutoScrollModifier } from '../../-private/auto-scroll.ts';

/** Upstream's `unsafeOverflowAutoScrollForElements()` args. */
export type UnsafeOverflowAutoScrollForElementsArgs = Parameters<
  typeof upstream
>[0];

export interface UnsafeOverflowAutoScrollForElementsSignature {
  Element: Element;
  Args: { Named: Omit<UnsafeOverflowAutoScrollForElementsArgs, 'element'> };
}

export const unsafeOverflowAutoScrollForElements =
  /* @__PURE__ */ makeAutoScrollModifier<UnsafeOverflowAutoScrollForElementsSignature>(
    upstream,
  );
