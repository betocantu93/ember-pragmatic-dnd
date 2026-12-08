/**
 * Ember binding for `@atlaskit/pragmatic-drag-and-drop/adapter/monitor-for-external`:
 * `monitorForExternal(this, args)` registers upstream `monitorForExternal(args)` until `this` is
 * destroyed, and returns tracked `MonitorState`.
 */
import { monitorForExternal as upstream } from '@atlaskit/pragmatic-drag-and-drop/adapter/monitor-for-external';
import type { ExternalDragType } from '@atlaskit/pragmatic-drag-and-drop/types';
import type { MonitorState } from '../state.ts';
import { monitor } from '../-private/monitor.ts';

export type {
  ExternalDragPayload,
  ExternalEventBasePayload,
  ExternalEventPayloadMap,
  ExternalMonitorGetFeedbackArgs,
  NativeMediaType,
} from '@atlaskit/pragmatic-drag-and-drop/adapter/external-adapter-types';

/** Upstream's `monitorForExternal()` args. */
export type ExternalMonitorArgs = Parameters<typeof upstream>[0];

export function monitorForExternal(
  owner: object,
  args: ExternalMonitorArgs = {},
): MonitorState<ExternalDragType> {
  return monitor<ExternalDragType>(owner, args, upstream);
}
