import { isDestroying, registerDestructor } from '@ember/destroyable';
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
 *
 * Ember runs destructors later, in the run loop, so between `destroy(owner)` and the upstream
 * cleanup the monitor is still registered: every callback checks `isDestroying(owner)` so that a
 * monitor removed during a drag (even inside one of its events) gets no further events, as an
 * upstream monitor does once its cleanup is called.
 */
export function monitor<DragType extends AllDragTypes>(
  owner: object,
  args: MonitorArgs<DragType>,
  register: (args: MonitorArgs<DragType>) => CleanupFn,
): MonitorState<DragType> {
  const state = new MonitorState<DragType>();
  type P = BaseEventPayload<DragType>;
  const live = () => !isDestroying(owner);
  const user: Record<string, unknown> = {};
  for (const [key, value] of Object.entries(args)) {
    user[key] =
      typeof value === 'function'
        ? (...a: unknown[]) => {
            if (live()) return (value as (...a: unknown[]) => unknown)(...a);
            // a destroyed monitor does not monitor (`canMonitor`), and handles no events
            return key === 'canMonitor' ? false : undefined;
          }
        : value;
  }
  const registered: MonitorArgs<DragType> = {
    ...user,
    onGenerateDragPreview: (p: P) => {
      if (!live()) return;
      state._start(p);
      callIfFunction(user['onGenerateDragPreview'], p);
    },
    onDragStart: (p: P) => {
      if (!live()) return;
      // External and text selection drags have no preview event: they start here.
      if (!state.isDragging) state._start(p);
      callIfFunction(user['onDragStart'], p);
    },
    onDropTargetChange: (p: P) => {
      if (!live()) return;
      state._change(p);
      callIfFunction(user['onDropTargetChange'], p);
    },
    onDrop: (p: P) => {
      if (!live()) return;
      state._drop();
      callIfFunction(user['onDrop'], p);
    },
  };
  const cleanup = register(registered);
  registerDestructor(owner, cleanup);
  return state;
}
