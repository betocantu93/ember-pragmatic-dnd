/**
 * Ember binding for `@atlaskit/pragmatic-drag-and-drop/adapter/drop-target-for-text-selection`:
 * `<div {{dropTargetForTextSelection ...args}}>` is upstream
 * `dropTargetForTextSelection({ element, ...args })` for the element's lifetime.
 */
import { dropTargetForTextSelection as upstream } from '@atlaskit/pragmatic-drag-and-drop/adapter/drop-target-for-text-selection';
import type { TextSelectionDragType } from '@atlaskit/pragmatic-drag-and-drop/types';
import type { DropTargetState } from '../state.ts';
import { makeDropTargetModifier } from '../-private/drop-target-modifier.ts';

export type {
  TextSelectionDragPayload,
  TextSelectionEventBasePayload,
  TextSelectionEventPayloadMap,
  TextSelectionDropTargetEventBasePayload,
  TextSelectionDropTargetEventPayloadMap,
  TextSelectionDropTargetGetFeedbackArgs,
} from '@atlaskit/pragmatic-drag-and-drop/adapter/text-selection-adapter-types';

/** Upstream's `dropTargetForTextSelection()` args. */
export type TextSelectionDropTargetArgs = Parameters<typeof upstream>[0];

export type TextSelectionDropTargetModifierArgs = Omit<
  TextSelectionDropTargetArgs,
  'element'
> & {
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  state?: DropTargetState<any, TextSelectionDragType>;
};

export interface DropTargetForTextSelectionSignature {
  Element: Element;
  Args: { Named: TextSelectionDropTargetModifierArgs };
}

// Text selection drags have no `onGenerateDragPreview` (the browser draws the selection).
export const dropTargetForTextSelection =
  /* @__PURE__ */ makeDropTargetModifier<DropTargetForTextSelectionSignature>(
    upstream,
    [
      'onDragStart',
      'onDrag',
      'onDropTargetChange',
      'onDrop',
      'onDragEnter',
      'onDragLeave',
    ],
  );
