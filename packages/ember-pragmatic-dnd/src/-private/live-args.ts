/**
 * Upstream keeps the args object it was given for a draggable, a drop target or an auto-scroll
 * element, and reads `args.canDrop`, `args.getData`, `args.onDrop`, ... at the moment it needs them
 * (`make-drop-target.ts`: `if (args.canDrop && !args.canDrop(feedback))`).
 *
 * So instead of re-registering whenever a template arg changes (what a React effect with deps
 * does), a modifier registers once per element and hands upstream an object whose properties are
 * getters over Ember's named args. Upstream then always sees the current arg, and an `undefined`
 * arg looks exactly like an option that was never passed, so upstream's own defaults apply.
 *
 * The named-args proxy is only read inside these getters, i.e. while upstream handles a drag event,
 * never while the modifier installs: the modifier consumes no args and never re-runs.
 */
export function liveArgs<T extends object>(
  base: Record<string, unknown>,
  named: Record<string, unknown>,
  keys: readonly string[],
  wrap: Partial<Record<string, (current: unknown) => unknown>> = {},
): T {
  const out = base;
  for (const key of keys) {
    const wrapper = wrap[key];
    Object.defineProperty(out, key, {
      enumerable: true,
      configurable: true,
      get: wrapper ? () => wrapper(named[key]) : () => named[key],
    });
  }
  return out as T;
}

/** Calls the user's callback, if any. Used by event wrappers that also update tracked state. */
export function callIfFunction(fn: unknown, payload: unknown): void {
  if (typeof fn === 'function') (fn as (payload: unknown) => void)(payload);
}

/** Shallow equality over own string and symbol keys (drop target data often uses symbol keys). */
export function shallowEqual(
  a: Record<string | symbol, unknown> | null | undefined,
  b: Record<string | symbol, unknown> | null | undefined,
): boolean {
  if (a === b) return true;
  if (!a || !b) return false;
  const keysA = Reflect.ownKeys(a);
  const keysB = Reflect.ownKeys(b);
  if (keysA.length !== keysB.length) return false;
  for (const key of keysA) {
    if (!Object.is(a[key], b[key])) return false;
  }
  return true;
}

import type Modifier from 'ember-modifier';
import type { ArgsFor } from 'ember-modifier';
import type Owner from '@ember/owner';

/** The class type of a modifier built by a factory (spelled out so declarations stay portable). */
export type ModifierClass<Signature> = new (
  owner: Owner,
  args: ArgsFor<Signature>,
) => Modifier<Signature>;
