/**
 * Ember binding for `@atlaskit/pragmatic-drag-and-drop/adapter/monitor-for-text-selection`:
 * `monitorForTextSelection(this, args)` registers upstream `monitorForTextSelection(args)` until
 * `this` is destroyed, and returns tracked `MonitorState`.
 */
import { monitorForTextSelection as upstream } from '@atlaskit/pragmatic-drag-and-drop/adapter/monitor-for-text-selection';
import type { TextSelectionDragType } from '@atlaskit/pragmatic-drag-and-drop/types';
import type { MonitorState } from '../state.ts';
import { monitor } from '../-private/monitor.ts';

/** Upstream's `monitorForTextSelection()` args. */
export type TextSelectionMonitorArgs = Parameters<typeof upstream>[0];

export function monitorForTextSelection(
  owner: object,
  args: TextSelectionMonitorArgs = {},
): MonitorState<TextSelectionDragType> {
  return monitor<TextSelectionDragType>(owner, args, upstream as never);
}
