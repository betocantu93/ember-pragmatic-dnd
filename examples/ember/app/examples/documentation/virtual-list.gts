/**
 * Port of `documentation/examples/virtual-list.tsx` (Pragmatic drag and drop's "Virtual list"
 * example): the list example with 200 items, virtualized. Upstream uses TanStack Virtual's React
 * adapter (`useVirtualizer`); this port drives `@tanstack/virtual-core`'s `Virtualizer` directly,
 * mirroring what the adapter does (mount on the scroll container, re-render on `onChange`).
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { htmlSafe } from '@ember/template';
import { registerDestructor, isDestroyed } from '@ember/destroyable';
import { modifier } from 'ember-modifier';
import type Owner from '@ember/owner';
import {
  Virtualizer,
  elementScroll,
  observeElementOffset,
  observeElementRect,
  type VirtualItem,
} from '@tanstack/virtual-core';
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
  type ElementDragPayload,
  type ElementDropTargetEventBasePayload,
} from 'ember-pragmatic-dnd';
import { autoScrollForElements } from 'ember-pragmatic-dnd/auto-scroll/element';
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
import { DragHandleButton } from 'ember-pragmatic-dnd/accessibility/drag-handle-button';
import { triggerPostMoveFlash } from '@atlaskit/pragmatic-drag-and-drop-flourish/trigger-post-move-flash';
import type { Edge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge';
import { attachClosestEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge/attach-closest-edge';
import { extractClosestEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge/extract-closest-edge';
import { getReorderDestinationIndex } from '@atlaskit/pragmatic-drag-and-drop-hitbox/util/get-reorder-destination-index';
import * as liveRegion from '@atlaskit/pragmatic-drag-and-drop-live-region';
import { pointerOutsideOfPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/pointer-outside-of-preview';
import { reorder } from '@atlaskit/pragmatic-drag-and-drop/utils/reorder';
import { setCustomNativeDragPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/set-custom-native-drag-preview';
import DropdownMenu from '#app/lib/ui/dropdown-menu.gts';
import { DropdownItemGroup } from '#app/lib/ui/dropdown-item-group.gts';
import { Avatar, Badge, Lozenge } from '#app/lib/ui/misc.gts';
import './virtual-list.css';

export const meta = { title: 'Virtual list', upstream: 'documentation/examples/virtual-list.tsx' };

type ItemPosition = 'first' | 'last' | 'middle' | 'only';

type CleanupFn = () => void;

type ItemEntry = { itemId: string; element: HTMLElement };

interface ListContext {
  getListLength: () => number;
  registerItem: (entry: ItemEntry) => CleanupFn;
  reorderItem: (args: { startIndex: number; indexOfTarget: number; closestEdgeOfTarget: Edge | null }) => void;
  instanceId: symbol;
}

type Item = { id: string; label: string };

const itemKey = Symbol('item');
type ItemData = { [itemKey]: true; item: Item; index: number; instanceId: symbol };

function getItemData({ item, index, instanceId }: { item: Item; index: number; instanceId: symbol }): ItemData {
  return { [itemKey]: true, item, index, instanceId };
}

function isItemData(data: Record<string | symbol, unknown>): data is ItemData {
  return data[itemKey] === true;
}

function getItemPosition({ index, items }: { index: number; items: Item[] }): ItemPosition {
  if (items.length === 1) return 'only';
  if (index === 0) return 'first';
  if (index === items.length - 1) return 'last';
  return 'middle';
}

const sizes = { item: { outer: 46, inner: 40 } };

type ItemState =
  | { type: 'idle' }
  | { type: 'preview'; container: HTMLElement }
  | { type: 'dragging' }
  | { type: 'is-over'; closestEdge: Edge | null };

const idleState: ItemState = { type: 'idle' };
const draggingState: ItemState = { type: 'dragging' };

class ListItem extends Component<{
  Args: { item: Item; index: number; virtualItem: VirtualItem; position: ItemPosition; list: ListContext };
}> {
  @tracked state: ItemState = idleState;
  @tracked dragHandle: HTMLElement | null = null;

  get data(): ItemData {
    return getItemData({ item: this.args.item, index: this.args.index, instanceId: this.args.list.instanceId });
  }

  get outerStyle() {
    const { virtualItem } = this.args;
    const isOver = this.state.type === 'is-over' && this.state.closestEdge;
    return htmlSafe(
      [
        `height: ${virtualItem.size}px`,
        `transform: translateY(${virtualItem.start}px)`,
        // Our items are pressed up next to each other, and are positioned using
        // `position:absolute`. The drop indicator of one item needs to sit partially on top of
        // the other item.
        isOver ? 'z-index: 1' : '',
      ].join('; '),
    );
  }

  get handleStyle() {
    return this.state.type !== 'idle' ? htmlSafe('pointer-events: none') : undefined;
  }

  get isDragging() {
    return this.state.type === 'dragging';
  }

  get closestEdge(): Edge | null {
    return this.state.type === 'is-over' ? this.state.closestEdge : null;
  }

  get previewContainer(): HTMLElement | null {
    return this.state.type === 'preview' ? this.state.container : null;
  }

  get isMoveUpDisabled() {
    return this.args.position === 'first' || this.args.position === 'only';
  }

  get isMoveDownDisabled() {
    return this.args.position === 'last' || this.args.position === 'only';
  }

  // The virtualizer reuses item slots (keyed by index): re-register when the item changes
  register = modifier((element: HTMLElement, [itemId]: [string]) =>
    this.args.list.registerItem({ itemId, element }),
  );

  setHandle = modifier((element: HTMLElement) => {
    this.dragHandle = element;
  });

  getInitialData = () => this.data;

  onGenerateDragPreview = ({ nativeSetDragImage }: { nativeSetDragImage: DataTransfer['setDragImage'] | null }) => {
    setCustomNativeDragPreview({
      nativeSetDragImage,
      getOffset: pointerOutsideOfPreview({ x: 'var(--ds-space-200, 16px)', y: 'var(--ds-space-100, 8px)' }),
      render: ({ container }) => {
        this.state = { type: 'preview', container };
        return () => {
          this.state = draggingState;
        };
      },
    });
  };

  onDragStart = () => {
    this.state = draggingState;
  };

  toIdle = () => {
    this.state = idleState;
  };

  canDrop = ({ source }: { source: ElementDragPayload }) =>
    isItemData(source.data) &&
    source.data.instanceId === this.args.list.instanceId &&
    source.data.item.id !== this.args.item.id;

  getIsSticky = () => true;

  getData = ({ input, element }: { input: Parameters<typeof attachClosestEdge>[1]['input']; element: Element }) =>
    attachClosestEdge(this.data, { element, input, allowedEdges: ['top', 'bottom'] });

  onDrag = ({ self }: ElementDropTargetEventBasePayload) => {
    const closestEdge = extractClosestEdge(self.data);
    if (this.state.type === 'is-over' && this.state.closestEdge === closestEdge) return;
    this.state = { type: 'is-over', closestEdge };
  };

  reorder = (indexOfTarget: number) => () =>
    this.args.list.reorderItem({ startIndex: this.args.index, indexOfTarget, closestEdgeOfTarget: null });

  moveToTop = this.reorder(0);
  moveUp = () => this.reorder(this.args.index - 1)();
  moveDown = () => this.reorder(this.args.index + 1)();
  moveToBottom = () => this.reorder(this.args.list.getListLength() - 1)();

  <template>
    <div class="vl-item-outer" style={{this.outerStyle}} data-testid="vl-item">
      {{! Positioning the drop indicator as a sibling so that its position:absolute does not need
          to take into account the borders of the item }}
      <div class="vl-item-relative">
        <div
          class="vl-item-inner {{if this.isDragging 'is-dragging'}}"
          data-item-id={{@item.id}}
          {{this.register @item.id}}
          {{draggable
            dragHandle=this.dragHandle
            getInitialData=this.getInitialData
            onGenerateDragPreview=this.onGenerateDragPreview
            onDragStart=this.onDragStart
            onDrop=this.toIdle
          }}
          {{dropTargetForElements
            canDrop=this.canDrop
            getIsSticky=this.getIsSticky
            getData=this.getData
            onDrag=this.onDrag
            onDragLeave=this.toIdle
            onDrop=this.toIdle
          }}
        >
          <DropdownMenu as |dd|>
            <DragHandleButton
              @label="Reorder {{@item.label}}"
              style={{this.handleStyle}}
              {{this.setHandle}}
              {{dd.trigger}}
            />
            <dd.Menu>
              <DropdownItemGroup>
                <dd.Item @onClick={{this.moveToTop}} @isDisabled={{this.isMoveUpDisabled}}>Move to top</dd.Item>
                <dd.Item @onClick={{this.moveUp}} @isDisabled={{this.isMoveUpDisabled}}>Move up</dd.Item>
                <dd.Item @onClick={{this.moveDown}} @isDisabled={{this.isMoveDownDisabled}}>Move down</dd.Item>
                <dd.Item @onClick={{this.moveToBottom}} @isDisabled={{this.isMoveDownDisabled}}>Move to bottom</dd.Item>
              </DropdownItemGroup>
            </dd.Menu>
          </DropdownMenu>
          <div class="vl-item-label">{{@item.label}}</div>
          <div class="vl-item-meta">
            <Badge>1</Badge>
            <Avatar @size="small" />
            <Lozenge>Todo</Lozenge>
          </div>
        </div>
        {{#if this.closestEdge}}
          <DropIndicator @edge={{this.closestEdge}} @gap="{{gap}}px" />
        {{/if}}
      </div>
    </div>
    {{#if this.previewContainer}}
      {{#in-element this.previewContainer insertBefore=null}}
        <div class="vl-item-preview">{{@item.label}}</div>
      {{/in-element}}
    {{/if}}
  </template>
}

const gap = sizes.item.outer - sizes.item.inner;

let count: number = 0;
function getItems({ amount }: { amount: number }): Item[] {
  return Array.from({ length: amount }, (): Item => {
    const id = `task:${count++}`;
    return { id, label: `Task: ${id}` };
  });
}

function getItemRegistry() {
  const registry = new Map<string, HTMLElement>();

  function register({ itemId, element }: ItemEntry) {
    registry.set(itemId, element);
    return function unregister() {
      // Due to how the virtualizer works, a new item can be mounted before an old item is
      // removed. We don't want `unregister` to remove a new registration
      if (registry.get(itemId) === element) registry.delete(itemId);
    };
  }

  function getElement(itemId: string): HTMLElement | null {
    return registry.get(itemId) ?? null;
  }

  return { register, getElement };
}

type LastCardMoved = { item: Item; previousIndex: number; currentIndex: number; numberOfItems: number };

export default class VirtualListExample extends Component {
  @tracked items: Item[] = getItems({ amount: 200 });
  @tracked virtualItems: VirtualItem[] = [];
  @tracked totalSize = 0;
  registry = getItemRegistry();
  scrollContainer: HTMLElement | null = null;
  // Isolated instances of this component from one another
  instanceId = Symbol('instance-id');

  rowVirtualizer = new Virtualizer<HTMLElement, Element>({
    count: this.items.length,
    getScrollElement: () => this.scrollContainer,
    estimateSize: () => sizes.item.outer,
    overscan: 2, // not sure if this is strictly needed, but just being safe
    observeElementRect,
    observeElementOffset,
    scrollToFn: elementScroll,
    // The React adapter re-renders on change; here, the tracked state the template reads is updated
    // (after the current render, as the virtualizer can notify while it mounts).
    onChange: () => this.scheduleSync(),
  });

  syncScheduled = false;
  scheduleSync() {
    if (this.syncScheduled) return;
    this.syncScheduled = true;
    queueMicrotask(() => {
      this.syncScheduled = false;
      if (isDestroyed(this)) return;
      this.virtualItems = this.rowVirtualizer.getVirtualItems();
      this.totalSize = this.rowVirtualizer.getTotalSize();
    });
  }

  canRespond = ({ source }: { source: ElementDragPayload }) =>
    isItemData(source.data) && source.data.instanceId === this.instanceId;

  constructor(owner: Owner, args: object) {
    super(owner, args);
    monitorForElements(this, {
      canMonitor: this.canRespond,
      onDrop: ({ location, source }) => {
        const target = location.current.dropTargets[0];
        if (!target) return;
        const sourceData = source.data;
        const targetData = target.data;
        if (!isItemData(sourceData) || !isItemData(targetData)) return;
        const indexOfTarget = this.items.findIndex((item) => item.id === targetData.item.id);
        if (indexOfTarget < 0) return;
        const closestEdgeOfTarget = extractClosestEdge(targetData);
        this.reorderItem({ startIndex: sourceData.index, indexOfTarget, closestEdgeOfTarget });
      },
    });
    // cleanup the live region when this component is finished
    registerDestructor(this, () => liveRegion.cleanup());
  }

  setupScrollContainer = modifier((element: HTMLElement) => {
    this.scrollContainer = element;
    const cleanup = this.rowVirtualizer._didMount();
    this.rowVirtualizer._willUpdate();
    this.scheduleSync();
    return () => {
      cleanup();
      this.scrollContainer = null;
    };
  });

  reorderItem = ({
    startIndex,
    indexOfTarget,
    closestEdgeOfTarget,
  }: {
    startIndex: number;
    indexOfTarget: number;
    closestEdgeOfTarget: Edge | null;
  }) => {
    const finishIndex = getReorderDestinationIndex({ startIndex, closestEdgeOfTarget, indexOfTarget, axis: 'vertical' });
    // If there would be no change, we skip the update
    if (finishIndex === startIndex) return;
    const item = this.items[startIndex]!;
    const numberOfItems = this.items.length;
    this.items = reorder({ list: this.items, startIndex, finishIndex });
    this.afterMove({ item, previousIndex: startIndex, currentIndex: finishIndex, numberOfItems });
  };

  afterMove({ item, previousIndex, currentIndex, numberOfItems }: LastCardMoved) {
    liveRegion.announce(
      `You've moved ${item.label} from position ${previousIndex + 1} to position ${currentIndex + 1} of ${numberOfItems}.`,
    );
    // Not sure why, but can only scroll to the updated index after a timeout
    setTimeout(() => {
      if (isDestroyed(this)) return;
      // need to make the item visible before it will appear in our registry
      this.rowVirtualizer.scrollToIndex(currentIndex);
      // Now waiting for new elements to be registered before we trigger a flash.
      // Unfortunately, there is no great way to wait for the virtualizer to update.
      setTimeout(() => {
        const element = this.registry.getElement(item.id);
        if (element) triggerPostMoveFlash(element);
      }, 100);
    });
  }

  context: ListContext = {
    registerItem: (entry) => this.registry.register(entry),
    reorderItem: (args) => this.reorderItem(args),
    instanceId: this.instanceId,
    getListLength: () => this.items.length,
  };

  get rows() {
    const { items } = this;
    return this.virtualItems.map((virtualItem) => ({
      virtualItem,
      item: items[virtualItem.index]!,
      index: virtualItem.index,
      position: getItemPosition({ index: virtualItem.index, items }),
    }));
  }

  get innerStyle() {
    return htmlSafe(`height: ${this.totalSize}px`);
  }

  <template>
    <div
      class="vl-scroll-container"
      data-testid="vl-scroll-container"
      {{this.setupScrollContainer}}
      {{autoScrollForElements canScroll=this.canRespond}}
    >
      <div class="vl-inner" style={{this.innerStyle}}>
        {{#each this.rows key="index" as |row|}}
          <ListItem
            @item={{row.item}}
            @virtualItem={{row.virtualItem}}
            @index={{row.index}}
            @position={{row.position}}
            @list={{this.context}}
          />
        {{/each}}
      </div>
    </div>
  </template>
}
