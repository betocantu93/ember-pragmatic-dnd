/**
 * Port of `documentation/examples/list.vr.ap.tsx` (Pragmatic drag and drop's "List" example):
 * a reorderable list with a drag handle that is also a menu button (the accessible alternative to
 * dragging), closest-edge drop indicators, a custom drag preview, a post-move flash and live
 * region announcements.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { schedule } from '@ember/runloop';
import { registerDestructor } from '@ember/destroyable';
import { modifier } from 'ember-modifier';
import type Owner from '@ember/owner';
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
  DraggableState,
  type ElementDropTargetEventBasePayload,
} from 'ember-pragmatic-dnd';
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
import { Avatar, Badge, Lozenge } from '#app/lib/ui/misc.gts';

export const meta = { title: 'List', upstream: 'documentation/examples/list.vr.ap.tsx' };

type ItemPosition = 'first' | 'last' | 'middle' | 'only';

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

interface ListContext {
  getListLength: () => number;
  registerItem: (entry: { itemId: string; element: HTMLElement }) => () => void;
  reorderItem: (args: { startIndex: number; indexOfTarget: number; closestEdgeOfTarget: Edge | null }) => void;
  instanceId: symbol;
}

class ListItem extends Component<{
  Args: { item: Item; index: number; position: ItemPosition; list: ListContext };
}> {
  drag = new DraggableState();
  @tracked closestEdge: Edge | null = null;
  @tracked previewContainer: HTMLElement | null = null;
  @tracked dragHandle: HTMLElement | null = null;

  get data(): ItemData {
    return getItemData({ item: this.args.item, index: this.args.index, instanceId: this.args.list.instanceId });
  }

  get isMoveUpDisabled() {
    return this.args.position === 'first' || this.args.position === 'only';
  }

  get isMoveDownDisabled() {
    return this.args.position === 'last' || this.args.position === 'only';
  }

  register = modifier((element: HTMLElement) =>
    this.args.list.registerItem({ itemId: this.args.item.id, element }),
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
        this.previewContainer = container;
        return () => {
          this.previewContainer = null;
        };
      },
    });
  };

  canDrop = ({ source }: { source: { data: Record<string | symbol, unknown> } }) =>
    isItemData(source.data) && source.data.instanceId === this.args.list.instanceId;

  getData = ({ input, element }: { input: Parameters<typeof attachClosestEdge>[1]['input']; element: Element }) =>
    attachClosestEdge(this.data, { element, input, allowedEdges: ['top', 'bottom'] });

  onChange = ({ source, self }: ElementDropTargetEventBasePayload) => {
    const isSource = source.element === this.dragHandle;
    if (isSource) {
      this.closestEdge = null;
      return;
    }
    const closestEdge = extractClosestEdge(self.data);
    const sourceIndex = source.data['index'];
    if (typeof sourceIndex !== 'number') return;
    const { index } = this.args;
    const isItemBeforeSource = index === sourceIndex - 1;
    const isItemAfterSource = index === sourceIndex + 1;
    const isDropIndicatorHidden =
      (isItemBeforeSource && closestEdge === 'bottom') || (isItemAfterSource && closestEdge === 'top');
    const next = isDropIndicatorHidden ? null : closestEdge;
    if (this.closestEdge !== next) this.closestEdge = next;
  };

  clearEdge = () => {
    this.closestEdge = null;
  };

  moveToTop = () =>
    this.args.list.reorderItem({ startIndex: this.args.index, indexOfTarget: 0, closestEdgeOfTarget: null });
  moveUp = () =>
    this.args.list.reorderItem({ startIndex: this.args.index, indexOfTarget: this.args.index - 1, closestEdgeOfTarget: null });
  moveDown = () =>
    this.args.list.reorderItem({ startIndex: this.args.index, indexOfTarget: this.args.index + 1, closestEdgeOfTarget: null });
  moveToBottom = () =>
    this.args.list.reorderItem({
      startIndex: this.args.index,
      indexOfTarget: this.args.list.getListLength() - 1,
      closestEdgeOfTarget: null,
    });

  <template>
    <div
      class="list-item-container"
      {{this.register}}
      {{dropTargetForElements
        canDrop=this.canDrop
        getData=this.getData
        onDragEnter=this.onChange
        onDrag=this.onChange
        onDragLeave=this.clearEdge
        onDrop=this.clearEdge
      }}
    >
      {{! We are applying the disabled effect to the inner element so that the border and drop indicator are not affected. }}
      <div class="list-item {{if this.drag.isDragging 'is-dragging'}}">
        <DropdownMenu as |dd|>
          <DragHandleButton
            @label="Reorder {{@item.label}}"
            {{this.setHandle}}
            {{dd.trigger}}
            {{draggable
              getInitialData=this.getInitialData
              onGenerateDragPreview=this.onGenerateDragPreview
              state=this.drag
            }}
          />
          <dd.Menu>
            <dd.Item @onClick={{this.moveToTop}} @isDisabled={{this.isMoveUpDisabled}}>Move to top</dd.Item>
            <dd.Item @onClick={{this.moveUp}} @isDisabled={{this.isMoveUpDisabled}}>Move up</dd.Item>
            <dd.Item @onClick={{this.moveDown}} @isDisabled={{this.isMoveDownDisabled}}>Move down</dd.Item>
            <dd.Item @onClick={{this.moveToBottom}} @isDisabled={{this.isMoveDownDisabled}}>Move to bottom</dd.Item>
          </dd.Menu>
        </DropdownMenu>
        <div class="list-item__label">{{@item.label}}</div>
        <div class="list-item__meta">
          <Badge>1</Badge>
          <Avatar @size="small" />
          <Lozenge>Todo</Lozenge>
        </div>
      </div>
      {{#if this.closestEdge}}
        <DropIndicator @edge={{this.closestEdge}} @gap="1px" />
      {{/if}}
    </div>
    {{#if this.previewContainer}}
      {{#in-element this.previewContainer insertBefore=null}}
        <div class="list-item-preview">{{@item.label}}</div>
      {{/in-element}}
    {{/if}}
  </template>
}

const defaultItems: Item[] = [
  { id: 'task-1', label: 'Organize a team-building event' },
  { id: 'task-2', label: 'Create and maintain office inventory' },
  { id: 'task-3', label: 'Update company website content' },
  { id: 'task-4', label: 'Plan and execute marketing campaigns' },
  { id: 'task-5', label: 'Coordinate employee training sessions' },
  { id: 'task-6', label: 'Manage facility maintenance' },
  { id: 'task-7', label: 'Organize customer feedback surveys' },
  { id: 'task-8', label: 'Coordinate travel arrangements' },
];

const position = (index: number, items: Item[]) => getItemPosition({ index, items });

export default class ListExample extends Component {
  @tracked items: Item[] = defaultItems;
  registry = new Map<string, HTMLElement>();
  // Isolated instances of this component from one another
  instanceId = Symbol('instance-id');

  constructor(owner: Owner, args: object) {
    super(owner, args);
    monitorForElements(this, {
      canMonitor: ({ source }) => isItemData(source.data) && source.data.instanceId === this.instanceId,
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
    // once a move is finished, we have some post move actions to take (after the re-render)
    schedule('afterRender', () => {
      const element = this.registry.get(item.id);
      if (element) triggerPostMoveFlash(element);
      liveRegion.announce(
        `You've moved ${item.label} from position ${startIndex + 1} to position ${finishIndex + 1} of ${numberOfItems}.`,
      );
    });
  };

  context: ListContext = {
    getListLength: () => this.items.length,
    registerItem: ({ itemId, element }) => {
      this.registry.set(itemId, element);
      return () => {
        if (this.registry.get(itemId) === element) this.registry.delete(itemId);
      };
    },
    reorderItem: (args) => this.reorderItem(args),
    instanceId: this.instanceId,
  };

  <template>
    <div class="list-container">
      {{! It is not expensive to pass `index` to items: when reordering, only two items' index change. }}
      {{#each this.items as |item index|}}
        <ListItem @item={{item}} @index={{index}} @position={{position index this.items}} @list={{this.context}} />
      {{/each}}
    </div>
  </template>
}
