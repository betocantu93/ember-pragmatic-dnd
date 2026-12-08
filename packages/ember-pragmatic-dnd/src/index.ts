/**
 * ember-pragmatic-dnd: Ember bindings for Pragmatic drag and drop.
 *
 * The root entry point covers the element adapter (dragging elements) and the tracked state
 * classes. The external and text selection adapters, auto-scroll and drop indicators have their
 * own entry points, mirroring upstream's, so an app only bundles what it imports:
 *
 * - `ember-pragmatic-dnd/adapter/element-adapter` (also re-exported here)
 * - `ember-pragmatic-dnd/adapter/drop-target-for-external`, `.../monitor-for-external`
 * - `ember-pragmatic-dnd/adapter/drop-target-for-text-selection`, `.../monitor-for-text-selection`
 * - `ember-pragmatic-dnd/auto-scroll/element`, `/external`, `/text-selection`, `/unsafe-overflow/*`
 * - `ember-pragmatic-dnd/drop-indicator/box`, `/border`, `/list-item`, `/tree-item`, `/group`
 */
export {
  draggable,
  dropTargetForElements,
  monitorForElements,
  type DraggableArgs,
  type DraggableModifierArgs,
  type DraggableSignature,
  type ElementDropTargetArgs,
  type ElementDropTargetModifierArgs,
  type DropTargetForElementsSignature,
  type ElementMonitorArgs,
  type ElementDragPayload,
  type ElementEventBasePayload,
  type ElementEventPayloadMap,
  type ElementDropTargetEventBasePayload,
  type ElementDropTargetEventPayloadMap,
  type ElementGetFeedbackArgs,
  type ElementDropTargetGetFeedbackArgs,
  type ElementMonitorGetFeedbackArgs,
} from './adapter/element-adapter.ts';
export {
  DraggableState,
  DropTargetState,
  MonitorState,
  type DraggableStatus,
} from './state.ts';
