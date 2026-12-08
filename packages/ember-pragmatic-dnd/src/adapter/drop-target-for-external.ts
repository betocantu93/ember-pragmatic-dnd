/**
 * Ember binding for `@atlaskit/pragmatic-drag-and-drop/adapter/drop-target-for-external`:
 * `<div {{dropTargetForExternal ...args}}>` is upstream `dropTargetForExternal({ element, ...args })`
 * for the element's lifetime.
 */
import { dropTargetForExternal as upstream } from '@atlaskit/pragmatic-drag-and-drop/adapter/drop-target-for-external';
import type { ExternalDragType } from '@atlaskit/pragmatic-drag-and-drop/types';
import type { DropTargetState } from '../state.ts';
import { makeDropTargetModifier } from '../-private/drop-target-modifier.ts';

export type {
  ExternalDragPayload,
  ExternalEventBasePayload,
  ExternalEventPayloadMap,
  ExternalDropTargetEventBasePayload,
  ExternalDropTargetEventPayloadMap,
  ExternalDropTargetGetFeedbackArgs,
  NativeMediaType,
} from '@atlaskit/pragmatic-drag-and-drop/adapter/external-adapter-types';

/** Upstream's `dropTargetForExternal()` args. */
export type ExternalDropTargetArgs = Parameters<typeof upstream>[0];

/** `{{dropTargetForExternal}}`'s named args: upstream's args without `element`, plus `state`. */
export type ExternalDropTargetModifierArgs = Omit<
  ExternalDropTargetArgs,
  'element'
> & {
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  state?: DropTargetState<any, ExternalDragType>;
};

export interface DropTargetForExternalSignature {
  Element: Element;
  Args: { Named: ExternalDropTargetModifierArgs };
}

// External drags have no `onGenerateDragPreview` (the preview belongs to another window or app).
export const dropTargetForExternal =
  /* @__PURE__ */ makeDropTargetModifier<DropTargetForExternalSignature>(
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
