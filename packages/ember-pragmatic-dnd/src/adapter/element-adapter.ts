/**
 * Ember bindings for `@atlaskit/pragmatic-drag-and-drop/adapter/element-adapter`.
 *
 * | upstream                          | Ember                                        |
 * | --------------------------------- | -------------------------------------------- |
 * | `draggable({ element, ...args })` | `<div {{draggable ...args}}>`                |
 * | `dropTargetForElements({...})`    | `<div {{dropTargetForElements ...args}}>`    |
 * | `monitorForElements(args)`        | `monitorForElements(this, args)`             |
 */
import Modifier from 'ember-modifier';
import { registerDestructor } from '@ember/destroyable';
import type Owner from '@ember/owner';
import type { ArgsFor } from 'ember-modifier';
import {
  draggable as upstreamDraggable,
  dropTargetForElements as upstreamDropTargetForElements,
  monitorForElements as upstreamMonitorForElements,
} from '@atlaskit/pragmatic-drag-and-drop/adapter/element-adapter';
import type {
  CleanupFn,
  ElementDragType,
  MonitorArgs,
} from '@atlaskit/pragmatic-drag-and-drop/types';
import type {
  DraggableState,
  DropTargetState,
  MonitorState,
} from '../state.ts';
import { callIfFunction, liveArgs } from '../-private/live-args.ts';
import { makeDropTargetModifier } from '../-private/drop-target-modifier.ts';
import { monitor } from '../-private/monitor.ts';

export type {
  ElementDragPayload,
  ElementEventBasePayload,
  ElementEventPayloadMap,
  ElementDropTargetEventBasePayload,
  ElementDropTargetEventPayloadMap,
  ElementGetFeedbackArgs,
  ElementDropTargetGetFeedbackArgs,
  ElementMonitorGetFeedbackArgs,
} from '@atlaskit/pragmatic-drag-and-drop/adapter/element-adapter';

/** Upstream's `draggable()` args. */
export type DraggableArgs = Parameters<typeof upstreamDraggable>[0];
/** Upstream's `dropTargetForElements()` args. */
export type ElementDropTargetArgs = Parameters<
  typeof upstreamDropTargetForElements
>[0];
/** Upstream's `monitorForElements()` args. */
export type ElementMonitorArgs = MonitorArgs<ElementDragType>;

/**
 * `{{draggable}}`'s named args: upstream's `draggable()` args without `element` (the modifier's
 * element), plus `state`.
 */
export type DraggableModifierArgs = Omit<
  DraggableArgs,
  'element' | 'dragHandle'
> & {
  /**
   * The part of the element that starts a drag. `null` (e.g. a ref not set yet) means no handle.
   * Read when a drag starts, so it can be set after the modifier installs.
   */
  dragHandle?: Element | null;
  /** Kept current with this draggable's lifecycle. */
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  state?: DraggableState<any>;
};

export interface DraggableSignature {
  Element: HTMLElement;
  Args: { Named: DraggableModifierArgs };
}

const DRAGGABLE_KEYS = [
  'dragHandle',
  'canDrag',
  'getInitialData',
  'getInitialDataForExternal',
  'onGenerateDragPreview',
  'onDragStart',
  'onDrag',
  'onDropTargetChange',
  'onDrop',
] as const;

/**
 * Makes the element draggable: `upstream draggable({ element, ...args })` for the element's
 * lifetime. Args are read when upstream needs them, so changing one never re-registers.
 *
 * ```gts
 * <div {{draggable getInitialData=(fn this.dataFor card) dragHandle=this.handle state=this.drag}}>
 * ```
 */
export class draggable extends Modifier<DraggableSignature> {
  private cleanup?: CleanupFn;

  constructor(owner: Owner, args: ArgsFor<DraggableSignature>) {
    super(owner, args);
    registerDestructor(this, () => {
      this.cleanup?.();
      this.cleanup = undefined;
    });
  }

  modify(
    element: HTMLElement,
    _positional: [],
    named: DraggableModifierArgs,
  ): void {
    if (this.cleanup) return;
    const args = named as Record<string, unknown>;
    const state = () => args['state'] as DraggableState | undefined;
    type P = Parameters<NonNullable<DraggableArgs['onDragStart']>>[0];
    const withState =
      (update: (s: DraggableState, p: P) => void) => (fn: unknown) => {
        if (typeof fn !== 'function' && !args['state']) return undefined;
        return (p: P) => {
          const s = state();
          if (s) update(s, p);
          callIfFunction(fn, p);
        };
      };
    this.cleanup = upstreamDraggable(
      liveArgs<DraggableArgs>({ element }, args, DRAGGABLE_KEYS, {
        // upstream reads `args.dragHandle` while a drag starts; `null` from a not-yet-set ref
        // means "no handle", like `undefined`.
        dragHandle: (value) => value ?? undefined,
        onGenerateDragPreview: withState((s, p) => s._preview(p)),
        onDragStart: withState((s, p) => s._start(p)),
        onDropTargetChange: withState((s, p) => s._change(p)),
        onDrop: withState((s) => s._drop()),
      }),
    );
  }
}

/** `{{dropTargetForElements}}`'s named args: upstream's args without `element`, plus `state`. */
export type ElementDropTargetModifierArgs = Omit<
  ElementDropTargetArgs,
  'element'
> & {
  /** Kept current while this target is dragged over. */
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  state?: DropTargetState<any, ElementDragType>;
};

export interface DropTargetForElementsSignature {
  Element: Element;
  Args: { Named: ElementDropTargetModifierArgs };
}

/**
 * Makes the element a drop target for draggable elements: upstream
 * `dropTargetForElements({ element, ...args })` for the element's lifetime.
 */
export const dropTargetForElements =
  /* @__PURE__ */ makeDropTargetModifier<DropTargetForElementsSignature>(
    upstreamDropTargetForElements,
  );

/**
 * Registers an element monitor that lives as long as `owner` (usually `this`, a component):
 * upstream `monitorForElements(args)`, cleaned up when `owner` is destroyed. Returns tracked
 * `MonitorState` (is something being dragged, what, over which targets).
 *
 * ```ts
 * monitor = monitorForElements(this, { onDrop: ({ source, location }) => this.move(...) });
 * ```
 */
export function monitorForElements(
  owner: object,
  args: ElementMonitorArgs = {},
): MonitorState<ElementDragType> {
  return monitor(owner, args, upstreamMonitorForElements);
}
