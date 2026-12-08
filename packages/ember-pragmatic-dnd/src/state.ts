import { tracked } from '@glimmer/tracking';
import type {
  AllDragTypes,
  BaseEventPayload,
  DragLocationHistory,
  DropTargetRecord,
  ElementDragType,
} from '@atlaskit/pragmatic-drag-and-drop/types';
import { shallowEqual } from './-private/live-args.ts';

/**
 * Where a draggable is in its lifecycle. Mirrors the `state` that upstream's examples keep per item
 * (`idle` / `preview` / `is-dragging`).
 *
 * - `idle`: not being dragged
 * - `preview`: `onGenerateDragPreview` fired, the browser is taking its drag image
 * - `dragging`: the drag has started (`onDragStart`) and has not ended yet
 */
export type DraggableStatus = 'idle' | 'preview' | 'dragging';

/**
 * Tracked state for one `{{draggable}}`. Pass it as `state=` and read it in templates:
 *
 * ```gts
 * dragState = new DraggableState();
 * <template>
 *   <div {{draggable getInitialData=this.data state=this.dragState}}
 *        class={{if this.dragState.isDragging "is-dragging"}}>
 * ```
 *
 * Fields change on lifecycle events only (preview, start, drop target change, drop), never per
 * pointer move, so a big list re-renders nothing while a drag moves within one target.
 */
export class DraggableState<
  TData extends Record<string, unknown> = Record<string, unknown>,
> {
  @tracked status: DraggableStatus = 'idle';
  /** The data from `getInitialData()`, while this element is being dragged. */
  @tracked data: TData | null = null;
  /** The drop targets currently under the user, innermost first. */
  @tracked dropTargets: DropTargetRecord[] = [];
  /** The location history as of the last lifecycle event. */
  @tracked location: DragLocationHistory | null = null;

  /** `true` from `onGenerateDragPreview` until the drop. */
  get isDragging(): boolean {
    return this.status !== 'idle';
  }

  /** @internal */
  _preview(payload: BaseEventPayload<ElementDragType>): void {
    this.status = 'preview';
    this.data = payload.source.data as TData;
    this.location = payload.location;
    this.dropTargets = payload.location.current.dropTargets;
  }

  /** @internal */
  _start(payload: BaseEventPayload<ElementDragType>): void {
    this.status = 'dragging';
    this.data = payload.source.data as TData;
    this.location = payload.location;
  }

  /** @internal */
  _change(payload: BaseEventPayload<ElementDragType>): void {
    this.location = payload.location;
    this.dropTargets = payload.location.current.dropTargets;
  }

  /** @internal */
  _drop(): void {
    this.status = 'idle';
    this.data = null;
    this.location = null;
    this.dropTargets = [];
  }
}

/**
 * Tracked state for one drop target (`{{dropTargetForElements}}`, `{{dropTargetForExternal}}`,
 * `{{dropTargetForTextSelection}}`). Pass it as `state=`.
 *
 * `TData` is what your `getData()` returns: `data` is this target's record as upstream built it
 * (`self.data`), so it includes anything a hitbox attached (closest edge, instruction). It is
 * refreshed on enter and, while dragging over, only when a value in it changed.
 */
export class DropTargetState<
  TData extends Record<string | symbol, unknown> = Record<
    string | symbol,
    unknown
  >,
  DragType extends AllDragTypes = ElementDragType,
> {
  /** The user is dragging over this drop target (or one of its children). */
  @tracked isDraggedOver = false;
  /** This target is the innermost drop target under the user. */
  @tracked isInnermost = false;
  /** What is being dragged over this target. */
  @tracked source: DragType['payload'] | null = null;
  /** This target's data (`self.data`), while dragged over. */
  @tracked data: TData | null = null;
  /** This target's drop effect (`self.dropEffect`), while dragged over. */
  @tracked dropEffect: DropTargetRecord['dropEffect'] | null = null;

  /** @internal */
  _update(
    payload: BaseEventPayload<DragType> & { self: DropTargetRecord },
  ): void {
    const { self, source, location } = payload;
    if (!this.isDraggedOver) this.isDraggedOver = true;
    if (this.source !== source) this.source = source;
    const innermost = location.current.dropTargets[0]?.element === self.element;
    if (this.isInnermost !== innermost) this.isInnermost = innermost;
    if (!shallowEqual(this.data, self.data)) this.data = self.data as TData;
    if (this.dropEffect !== self.dropEffect) this.dropEffect = self.dropEffect;
  }

  /** @internal */
  _reset(): void {
    if (!this.isDraggedOver && this.source === null) return;
    this.isDraggedOver = false;
    this.isInnermost = false;
    this.source = null;
    this.data = null;
    this.dropEffect = null;
  }
}

/**
 * Tracked state of a monitor: is anything (that this monitor can see) being dragged, and what.
 * Returned by `monitorForElements(this, ...)` and friends.
 */
export class MonitorState<DragType extends AllDragTypes = ElementDragType> {
  @tracked isDragging = false;
  @tracked source: DragType['payload'] | null = null;
  /** The drop targets currently under the user, innermost first. Updated when they change. */
  @tracked dropTargets: DropTargetRecord[] = [];
  /** The location history as of the last lifecycle event (start, drop target change, drop). */
  @tracked location: DragLocationHistory | null = null;

  /** @internal */
  _start(payload: BaseEventPayload<DragType>): void {
    this.isDragging = true;
    this.source = payload.source;
    this.location = payload.location;
    this.dropTargets = payload.location.current.dropTargets;
  }

  /** @internal */
  _change(payload: BaseEventPayload<DragType>): void {
    this.location = payload.location;
    this.dropTargets = payload.location.current.dropTargets;
  }

  /** @internal */
  _drop(): void {
    this.isDragging = false;
    this.source = null;
    this.location = null;
    this.dropTargets = [];
  }
}
