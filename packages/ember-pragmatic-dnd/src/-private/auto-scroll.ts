import Modifier from 'ember-modifier';
import { registerDestructor } from '@ember/destroyable';
import type Owner from '@ember/owner';
import type { ArgsFor } from 'ember-modifier';
import type { CleanupFn } from '@atlaskit/pragmatic-drag-and-drop/types';
import { liveArgs, type ModifierClass } from './live-args.ts';

const KEYS = [
  'canScroll',
  'getAllowedAxis',
  'getConfiguration',
  'getOverflow',
] as const;

/**
 * Auto-scroll modifiers: upstream's element registry keeps the args object (`make-api.ts`:
 * `elementRegistry.set(args.element, args)`), so live getters work here as for drop targets.
 */
export function makeAutoScrollModifier<Signature>(
  register: (args: never) => CleanupFn,
): ModifierClass<Signature> {
  return class AutoScrollModifier extends Modifier<Signature> {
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
        liveArgs<never>({ element }, named as Record<string, unknown>, KEYS),
      );
    }
  };
}

/** `autoScrollWindowFor*(this, args)`: upstream copies these args, so register them as given. */
export function registerForOwner<Args>(
  owner: object,
  args: Args,
  register: (args: Args) => CleanupFn,
): void {
  registerDestructor(owner, register(args));
}
