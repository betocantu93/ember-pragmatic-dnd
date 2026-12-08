/**
 * Ember binding for `@atlaskit/pragmatic-drag-and-drop-auto-scroll/unsafe-overflow/text-selection`:
 * `<div {{unsafeOverflowAutoScrollForTextSelection getOverflow=... }}>` is upstream
 * `unsafeOverflowAutoScrollForTextSelection({ element, ...args })` for the element's lifetime.
 *
 * Requires the optional peer dependency `@atlaskit/pragmatic-drag-and-drop-auto-scroll`.
 */
import { unsafeOverflowAutoScrollForTextSelection as upstream } from '@atlaskit/pragmatic-drag-and-drop-auto-scroll/unsafe-overflow/text-selection';
import { makeAutoScrollModifier } from '../../-private/auto-scroll.ts';

/** Upstream's `unsafeOverflowAutoScrollForTextSelection()` args. */
export type UnsafeOverflowAutoScrollForTextSelectionArgs = Parameters<
  typeof upstream
>[0];

export interface UnsafeOverflowAutoScrollForTextSelectionSignature {
  Element: Element;
  Args: {
    Named: Omit<UnsafeOverflowAutoScrollForTextSelectionArgs, 'element'>;
  };
}

export const unsafeOverflowAutoScrollForTextSelection =
  /* @__PURE__ */ makeAutoScrollModifier<UnsafeOverflowAutoScrollForTextSelectionSignature>(
    upstream,
  );
