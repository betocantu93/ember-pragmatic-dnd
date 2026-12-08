import Modifier from 'ember-modifier';
import { registerDestructor } from '@ember/destroyable';
import type Owner from '@ember/owner';
import type { ArgsFor } from 'ember-modifier';
import type {
  AllDragTypes,
  BaseEventPayload,
  CleanupFn,
  DropTargetRecord,
} from '@atlaskit/pragmatic-drag-and-drop/types';
import type { DropTargetState } from '../state.ts';
import { callIfFunction, liveArgs, type ModifierClass } from './live-args.ts';

type Payload = BaseEventPayload<AllDragTypes> & { self: DropTargetRecord };
type AnyState = DropTargetState<Record<string | symbol, unknown>, AllDragTypes>;

/** Options every drop target accepts, in all three adapters. */
const FEEDBACK_KEYS = [
  'getData',
  'canDrop',
  'getDropEffect',
  'getIsSticky',
] as const;
const EVENT_KEYS = [
  'onGenerateDragPreview',
  'onDragStart',
  'onDrag',
  'onDropTargetChange',
  'onDrop',
  'onDragEnter',
  'onDragLeave',
] as const;

function isOver(payload: Payload): boolean {
  return payload.location.current.dropTargets.some(
    (t) => t.element === payload.self.element,
  );
}

/**
 * Builds the args object for an upstream `dropTargetFor*()` call: live getters over the modifier's
 * named args, plus event wrappers that keep an optional `state=` (a `DropTargetState`) current.
 */
export function dropTargetArgs(
  element: Element,
  named: Record<string, unknown>,
  eventKeys: readonly string[] = EVENT_KEYS,
): Record<string, unknown> {
  const state = (): AnyState | undefined =>
    named['state'] as AnyState | undefined;

  const withState =
    (key: string, update: (s: AnyState, payload: Payload) => void) =>
    (fn: unknown) => {
      // No callback and no state: behave as if the option was never passed.
      if (typeof fn !== 'function' && !named['state']) return undefined;
      return (payload: Payload) => {
        const s = state();
        if (s) update(s, payload);
        callIfFunction(fn, payload);
      };
    };

  const wrap: Record<string, (current: unknown) => unknown> = {
    onDragEnter: withState('onDragEnter', (s, p) => s._update(p)),
    onDrag: withState('onDrag', (s, p) => s._update(p)),
    onDropTargetChange: withState('onDropTargetChange', (s, p) =>
      isOver(p) ? s._update(p) : s._reset(),
    ),
    onDragLeave: withState('onDragLeave', (s) => s._reset()),
    onDrop: withState('onDrop', (s) => s._reset()),
  };
  for (const key of Object.keys(wrap)) {
    if (!eventKeys.includes(key)) delete wrap[key];
  }

  return liveArgs({ element }, named, [...FEEDBACK_KEYS, ...eventKeys], wrap);
}

/**
 * Shared implementation of `{{dropTargetForElements}}`, `{{dropTargetForExternal}}` and
 * `{{dropTargetForTextSelection}}`: register once on install, clean up on teardown.
 */
export function makeDropTargetModifier<Signature>(
  register: (args: never) => CleanupFn,
  eventKeys: readonly string[] = EVENT_KEYS,
): ModifierClass<Signature> {
  return class DropTargetModifier extends Modifier<Signature> {
    cleanup?: CleanupFn;

    constructor(owner: Owner, args: ArgsFor<Signature>) {
      super(owner, args);
      registerDestructor(this, () => {
        this.cleanup?.();
        this.cleanup = undefined;
      });
    }

    modify(element: unknown, _positional: unknown, named: unknown): void {
      if (this.cleanup) return;
      this.cleanup = register(
        dropTargetArgs(
          element as Element,
          named as Record<string, unknown>,
          eventKeys,
        ) as never,
      );
    }
  };
}
