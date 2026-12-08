import { registerDestructor } from '@ember/destroyable';
import type {
  AllDragTypes,
  BaseEventPayload,
  CleanupFn,
  MonitorArgs,
} from '@atlaskit/pragmatic-drag-and-drop/types';
import { MonitorState } from '../state.ts';
import { callIfFunction } from './live-args.ts';

/**
 * Shared implementation of `monitorForElements(this, args)` and friends.
 *
 * Upstream's `monitorFor*()` copies its args (`{ ...args }` in `make-monitor.ts`), so there is
 * nothing live to keep: the monitor is registered now, with the args given, and removed when
 * `owner` is destroyed. Callbacks normally close over `this`, so they see current component state.
 */
export function monitor<DragType extends AllDragTypes>(
  owner: object,
  args: MonitorArgs<DragType>,
  register: (args: MonitorArgs<DragType>) => CleanupFn,
): MonitorState<DragType> {
  const state = new MonitorState<DragType>();
  type P = BaseEventPayload<DragType>;
  const user = args as Record<string, unknown>;
  const cleanup = register({
    ...args,
    onGenerateDragPreview: (p: P) => {
      state._start(p);
      callIfFunction(user['onGenerateDragPreview'], p);
    },
    onDragStart: (p: P) => {
      // External and text selection drags have no preview event: they start here.
      if (!state.isDragging) state._start(p);
      callIfFunction(user['onDragStart'], p);
    },
    onDropTargetChange: (p: P) => {
      state._change(p);
      callIfFunction(user['onDropTargetChange'], p);
    },
    onDrop: (p: P) => {
      state._drop();
      callIfFunction(user['onDrop'], p);
    },
  } as MonitorArgs<DragType>);
  registerDestructor(owner, cleanup);
  return state;
}
