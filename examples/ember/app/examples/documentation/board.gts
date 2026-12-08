/**
 * Port of `documentation/examples/board.vr.ap.tsx` (Pragmatic drag and drop's "Board" example) and
 * its pieces (`examples/pieces/board/*`, `examples/data/people`): a board whose columns and cards
 * can be reordered and moved by dragging, with action menus as the accessible alternative to
 * dragging, closest-edge drop indicators, auto-scrolling, a post-move flash, live region
 * announcements and focus restoration after a card moves to another column.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn } from '@ember/helper';
import { schedule } from '@ember/runloop';
import { htmlSafe } from '@ember/template';
import { registerDestructor } from '@ember/destroyable';
import { modifier } from 'ember-modifier';
import type Owner from '@ember/owner';
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
  type ElementDragPayload,
  type ElementDropTargetEventBasePayload,
} from 'ember-pragmatic-dnd';
import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external';
import { autoScrollForElements, autoScrollWindowForElements } from 'ember-pragmatic-dnd/auto-scroll/element';
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
import { triggerPostMoveFlash } from '@atlaskit/pragmatic-drag-and-drop-flourish/trigger-post-move-flash';
import type { Edge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge';
import { attachClosestEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge/attach-closest-edge';
import { extractClosestEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge/extract-closest-edge';
import { getReorderDestinationIndex } from '@atlaskit/pragmatic-drag-and-drop-hitbox/util/get-reorder-destination-index';
import * as liveRegion from '@atlaskit/pragmatic-drag-and-drop-live-region';
import { centerUnderPointer } from '@atlaskit/pragmatic-drag-and-drop/utils/center-under-pointer';
import { preserveOffsetOnSource } from '@atlaskit/pragmatic-drag-and-drop/utils/preserve-offset-on-source';
import { reorder } from '@atlaskit/pragmatic-drag-and-drop/utils/reorder';
import { setCustomNativeDragPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/set-custom-native-drag-preview';
import type { DragLocationHistory, Input } from '@atlaskit/pragmatic-drag-and-drop/types';
import DropdownMenu, { type DropdownMenuSignature } from '#app/lib/ui/dropdown-menu.gts';
import { DropdownItemGroup } from '#app/lib/ui/dropdown-item-group.gts';
import { Icon, IconButton } from '#app/lib/ui/button.gts';
import { Avatar } from '#app/lib/ui/misc.gts';
import { type ColumnMap, type ColumnType, getBasicData, type Person } from '#app/lib/data/people/index.ts';
import './board.css';

export const meta = { title: 'Board', upstream: 'documentation/examples/board.vr.ap.tsx' };

type Outcome =
  | { type: 'column-reorder'; columnId: string; startIndex: number; finishIndex: number }
  | { type: 'card-reorder'; columnId: string; startIndex: number; finishIndex: number }
  | {
      type: 'card-move';
      finishColumnId: string;
      itemIndexInStartColumn: number;
      itemIndexInFinishColumn: number;
    };

type Trigger = 'pointer' | 'keyboard';

type Operation = { trigger: Trigger; outcome: Outcome };

type BoardState = { columnMap: ColumnMap; orderedColumnIds: string[]; lastOperation: Operation | null };

type CleanupFn = () => void;

/** A dropdown menu's item component (`dd.Item`). */
type MenuItem = DropdownMenuSignature['Blocks']['default'][0]['Item'];

type CardEntry = { element: HTMLElement; actionMenuTrigger: HTMLElement };
type ColumnEntry = { element: HTMLElement };

/**
 * Registering cards and their action menu trigger element,
 * so that we can restore focus to the trigger when a card moves between columns.
 * (`examples/pieces/board/registry.ts`)
 */
function createRegistry() {
  const cards = new Map<string, CardEntry>();
  const columns = new Map<string, ColumnEntry>();

  // A card that moves column is a new component: its entry can be registered before the old
  // one is cleaned up, so cleanups only remove their own entry.
  function registerCard({ cardId, entry }: { cardId: string; entry: CardEntry }): CleanupFn {
    cards.set(cardId, entry);
    return () => {
      if (cards.get(cardId) === entry) cards.delete(cardId);
    };
  }

  function registerColumn({ columnId, entry }: { columnId: string; entry: ColumnEntry }): CleanupFn {
    columns.set(columnId, entry);
    return () => {
      if (columns.get(columnId) === entry) columns.delete(columnId);
    };
  }

  return {
    registerCard,
    registerColumn,
    getCard: (cardId: string) => cards.get(cardId),
    getColumn: (columnId: string) => columns.get(columnId),
  };
}

/** `examples/pieces/board/board-context.tsx` */
interface BoardContextValue {
  getColumns: () => ColumnType[];
  reorderColumn: (args: { startIndex: number; finishIndex: number }) => void;
  reorderCard: (args: { columnId: string; startIndex: number; finishIndex: number }) => void;
  moveCard: (args: {
    startColumnId: string;
    finishColumnId: string;
    itemIndexInStartColumn: number;
    itemIndexInFinishColumn?: number;
  }) => void;
  registerCard: (args: { cardId: string; entry: CardEntry }) => CleanupFn;
  registerColumn: (args: { columnId: string; entry: ColumnEntry }) => CleanupFn;
  instanceId: symbol;
}

/* ------------------------------------------------------------------------------------------------
 * Card (`examples/pieces/board/card.tsx`)
 * ---------------------------------------------------------------------------------------------- */

type CardState =
  | { type: 'idle' }
  | { type: 'preview'; container: HTMLElement; rect: DOMRect }
  | { type: 'dragging' };

const idleState: CardState = { type: 'idle' };
const draggingState: CardState = { type: 'dragging' };

/** The card's action menu: reorder within its column, or move to another column. */
class CardMenuItems extends Component<{
  Args: { item: Person; column: ColumnType; board: BoardContextValue; Item: MenuItem };
}> {
  get numCards() {
    return this.args.column.items.length;
  }

  get startIndex() {
    return this.args.column.items.findIndex((item) => item.userId === this.args.item.userId);
  }

  get isMoveUpDisabled() {
    return this.startIndex === 0;
  }

  get isMoveDownDisabled() {
    return this.startIndex === this.numCards - 1;
  }

  get moveColumnOptions() {
    return this.args.board.getColumns().filter((column) => column.columnId !== this.args.column.columnId);
  }

  reorder = (finishIndex: number) => {
    this.args.board.reorderCard({ columnId: this.args.column.columnId, startIndex: this.startIndex, finishIndex });
  };

  moveToTop = () => this.reorder(0);
  moveUp = () => this.reorder(this.startIndex - 1);
  moveDown = () => this.reorder(this.startIndex + 1);
  moveToBottom = () => this.reorder(this.numCards - 1);

  moveTo = (targetColumn: ColumnType) => {
    this.args.board.moveCard({
      startColumnId: this.args.column.columnId,
      finishColumnId: targetColumn.columnId,
      itemIndexInStartColumn: this.startIndex,
    });
  };

  <template>
    <DropdownItemGroup @title="Reorder">
      <@Item @onClick={{this.moveToTop}} @isDisabled={{this.isMoveUpDisabled}}>Move to top</@Item>
      <@Item @onClick={{this.moveUp}} @isDisabled={{this.isMoveUpDisabled}}>Move up</@Item>
      <@Item @onClick={{this.moveDown}} @isDisabled={{this.isMoveDownDisabled}}>Move down</@Item>
      <@Item @onClick={{this.moveToBottom}} @isDisabled={{this.isMoveDownDisabled}}>Move to bottom</@Item>
    </DropdownItemGroup>
    {{#if this.moveColumnOptions.length}}
      <DropdownItemGroup @title="Move to">
        {{#each this.moveColumnOptions key="columnId" as |column|}}
          <@Item @onClick={{fn this.moveTo column}}>{{column.title}}</@Item>
        {{/each}}
      </DropdownItemGroup>
    {{/if}}
  </template>
}

class CardPrimitive extends Component<{
  Element: HTMLDivElement;
  Args: {
    item: Person;
    state: CardState;
    closestEdge: Edge | null;
    column: ColumnType;
    board: BoardContextValue;
    onActionMenuTrigger?: (element: HTMLElement) => void;
  };
}> {
  setActionMenuTrigger = modifier((element: HTMLElement) => {
    this.args.onActionMenuTrigger?.(element);
  });

  get stateClass() {
    return `is-${this.args.state.type}`;
  }

  <template>
    <div class="board-card {{this.stateClass}}" data-testid="item-{{@item.userId}}" ...attributes>
      <span class="board-card__avatar">
        <Avatar @size="large" @src={{@item.avatarUrl}} />
      </span>
      <div class="board-card__text">
        <span class="board-heading-xsmall">{{@item.name}}</span>
        <small class="board-card__role">{{@item.role}}</small>
      </div>
      <div class="board-card__button">
        <DropdownMenu as |dd|>
          <IconButton
            @label="Move {{@item.name}}"
            @appearance="default"
            @spacing="compact"
            {{this.setActionMenuTrigger}}
            {{dd.trigger}}
          >
            <Icon @name="show-more-horizontal" @size="small" />
          </IconButton>
          <dd.Menu>
            <CardMenuItems @item={{@item}} @column={{@column}} @board={{@board}} @Item={{dd.Item}} />
          </dd.Menu>
        </DropdownMenu>
      </div>
      {{#if @closestEdge}}
        <DropIndicator @edge={{@closestEdge}} @gap="var(--ds-space-100)" />
      {{/if}}
    </div>
  </template>
}

const sizeStyle = (rect: DOMRect) =>
  /**
   * Ensuring the preview has the same dimensions as the original.
   *
   * Using `border-box` sizing here is not necessary in this
   * specific example, but it is safer to include generally.
   */
  htmlSafe(`box-sizing: border-box; width: ${rect.width}px; height: ${rect.height}px;`);

class Card extends Component<{ Args: { item: Person; column: ColumnType; board: BoardContextValue } }> {
  @tracked closestEdge: Edge | null = null;
  @tracked state: CardState = idleState;
  element: HTMLElement | null = null;
  actionMenuTrigger: HTMLElement | null = null;

  get previewState() {
    return this.state.type === 'preview' ? this.state : null;
  }

  register = modifier((element: HTMLElement) => {
    this.element = element;
    // eslint-disable-next-line @typescript-eslint/no-this-alias
    const card = this;
    return this.args.board.registerCard({
      cardId: this.args.item.userId,
      entry: {
        element,
        // the trigger is a descendant: read it when needed rather than relying on modifier order
        get actionMenuTrigger() {
          return card.actionMenuTrigger!;
        },
      },
    });
  });

  onActionMenuTrigger = (element: HTMLElement) => {
    this.actionMenuTrigger = element;
  };

  getInitialData = () => ({ type: 'card', itemId: this.args.item.userId, instanceId: this.args.board.instanceId });

  onGenerateDragPreview = ({
    location,
    source,
    nativeSetDragImage,
  }: {
    location: DragLocationHistory;
    source: ElementDragPayload;
    nativeSetDragImage: DataTransfer['setDragImage'] | null;
  }) => {
    const element = this.element!;
    const rect = source.element.getBoundingClientRect();

    setCustomNativeDragPreview({
      nativeSetDragImage,
      getOffset: preserveOffsetOnSource({ element, input: location.current.input }),
      render: ({ container }) => {
        this.state = { type: 'preview', container, rect };
        return () => {
          this.state = draggingState;
        };
      },
    });
  };

  onDragStart = () => {
    this.state = draggingState;
  };

  onDrop = () => {
    this.state = idleState;
  };

  canDrop = ({ source }: { source: ElementDragPayload }) =>
    source.data['instanceId'] === this.args.board.instanceId && source.data['type'] === 'card';

  getIsSticky = () => true;

  getData = ({ input, element }: { input: Input; element: Element }) => {
    const data = { type: 'card', itemId: this.args.item.userId };
    return attachClosestEdge(data, { input, element, allowedEdges: ['top', 'bottom'] });
  };

  onDragOver = (args: ElementDropTargetEventBasePayload) => {
    if (args.source.data['itemId'] !== this.args.item.userId) {
      const closestEdge = extractClosestEdge(args.self.data);
      if (this.closestEdge !== closestEdge) this.closestEdge = closestEdge;
    }
  };

  clearClosestEdge = () => {
    this.closestEdge = null;
  };

  <template>
    <CardPrimitive
      @item={{@item}}
      @state={{this.state}}
      @closestEdge={{this.closestEdge}}
      @column={{@column}}
      @board={{@board}}
      @onActionMenuTrigger={{this.onActionMenuTrigger}}
      {{this.register}}
      {{draggable
        getInitialData=this.getInitialData
        onGenerateDragPreview=this.onGenerateDragPreview
        onDragStart=this.onDragStart
        onDrop=this.onDrop
      }}
      {{dropTargetForExternal}}
      {{dropTargetForElements
        canDrop=this.canDrop
        getIsSticky=this.getIsSticky
        getData=this.getData
        onDragEnter=this.onDragOver
        onDrag=this.onDragOver
        onDragLeave=this.clearClosestEdge
        onDrop=this.clearClosestEdge
      }}
    />
    {{#if this.previewState}}
      {{#in-element this.previewState.container insertBefore=null}}
        <div style={{sizeStyle this.previewState.rect}}>
          <CardPrimitive
            @item={{@item}}
            @state={{this.previewState}}
            @closestEdge={{null}}
            @column={{@column}}
            @board={{@board}}
          />
        </div>
      {{/in-element}}
    {{/if}}
  </template>
}

/* ------------------------------------------------------------------------------------------------
 * Column (`examples/pieces/board/column.tsx`)
 * ---------------------------------------------------------------------------------------------- */

/**
 * Note: not making `'is-dragging'` a `State` as it is
 * a _parallel_ state to `'is-column-over'`.
 *
 * Our board allows you to be over the column that is currently dragging
 */
type ColumnState =
  | { type: 'idle' }
  | { type: 'is-card-over' }
  | { type: 'is-column-over'; closestEdge: Edge | null }
  | { type: 'generate-safari-column-preview'; container: HTMLElement }
  | { type: 'generate-column-preview' };

// stable state objects
const idle: ColumnState = { type: 'idle' };
const isCardOver: ColumnState = { type: 'is-card-over' };

/** The column's action menu: move the column left or right. */
class ColumnMenuItems extends Component<{
  Args: { column: ColumnType; board: BoardContextValue; Item: MenuItem };
}> {
  get columns() {
    return this.args.board.getColumns();
  }

  get startIndex() {
    return this.columns.findIndex((column) => column.columnId === this.args.column.columnId);
  }

  moveLeft = () => this.args.board.reorderColumn({ startIndex: this.startIndex, finishIndex: this.startIndex - 1 });
  moveRight = () => this.args.board.reorderColumn({ startIndex: this.startIndex, finishIndex: this.startIndex + 1 });

  get isMoveLeftDisabled() {
    return this.startIndex === 0;
  }

  get isMoveRightDisabled() {
    return this.startIndex === this.columns.length - 1;
  }

  <template>
    <DropdownItemGroup>
      <@Item @onClick={{this.moveLeft}} @isDisabled={{this.isMoveLeftDisabled}}>Move left</@Item>
      <@Item @onClick={{this.moveRight}} @isDisabled={{this.isMoveRightDisabled}}>Move right</@Item>
    </DropdownItemGroup>
  </template>
}

class Column extends Component<{ Args: { column: ColumnType; board: BoardContextValue } }> {
  @tracked state: ColumnState = idle;
  @tracked isDragging = false;
  header: HTMLElement | null = null;

  get columnId() {
    return this.args.column.columnId;
  }

  get instanceId() {
    return this.args.board.instanceId;
  }

  get stateClass() {
    return `is-${this.state.type}`;
  }

  get columnOverEdge() {
    return this.state.type === 'is-column-over' ? this.state.closestEdge : null;
  }

  get safariPreviewContainer() {
    return this.state.type === 'generate-safari-column-preview' ? this.state.container : null;
  }

  register = modifier((element: HTMLElement) =>
    this.args.board.registerColumn({ columnId: this.columnId, entry: { element } }),
  );

  setHeader = modifier((element: HTMLElement) => {
    this.header = element;
  });

  // Column draggable

  getInitialData = () => ({ columnId: this.columnId, type: 'column', instanceId: this.instanceId });

  onGenerateDragPreview = ({ nativeSetDragImage }: { nativeSetDragImage: DataTransfer['setDragImage'] | null }) => {
    const isSafari: boolean = navigator.userAgent.includes('AppleWebKit') && !navigator.userAgent.includes('Chrome');

    if (!isSafari) {
      this.state = { type: 'generate-column-preview' };
      return;
    }
    setCustomNativeDragPreview({
      getOffset: centerUnderPointer,
      render: ({ container }) => {
        this.state = { type: 'generate-safari-column-preview', container };
        return () => {
          this.state = idle;
        };
      },
      nativeSetDragImage,
    });
  };

  onColumnDragStart = () => {
    this.isDragging = true;
  };

  onColumnDrop = () => {
    this.state = idle;
    this.isDragging = false;
  };

  // Drop target for cards (the inner element)

  canDropCard = ({ source }: { source: ElementDragPayload }) =>
    source.data['instanceId'] === this.instanceId && source.data['type'] === 'card';

  getCardTargetData = () => ({ columnId: this.columnId });

  getIsSticky = () => true;

  setCardOver = () => {
    this.state = isCardOver;
  };

  setIdle = () => {
    this.state = idle;
  };

  // Drop target for columns (the outer element)

  canDropColumn = ({ source }: { source: ElementDragPayload }) =>
    source.data['instanceId'] === this.instanceId && source.data['type'] === 'column';

  getColumnTargetData = ({ input, element }: { input: Input; element: Element }) => {
    const data = { columnId: this.columnId };
    return attachClosestEdge(data, { input, element, allowedEdges: ['left', 'right'] });
  };

  onColumnOver = (args: ElementDropTargetEventBasePayload) => {
    // skip re-render if edge is not changing
    const closestEdge: Edge | null = extractClosestEdge(args.self.data);
    const current = this.state;
    if (current.type === 'is-column-over' && current.closestEdge === closestEdge) return;
    this.state = { type: 'is-column-over', closestEdge };
  };

  canScroll = ({ source }: { source: ElementDragPayload }) =>
    source.data['instanceId'] === this.instanceId && source.data['type'] === 'card';

  <template>
    <div
      class="board-column {{this.stateClass}}"
      data-testid="column-{{this.columnId}}"
      {{this.register}}
      {{draggable
        dragHandle=this.header
        getInitialData=this.getInitialData
        onGenerateDragPreview=this.onGenerateDragPreview
        onDragStart=this.onColumnDragStart
        onDrop=this.onColumnDrop
      }}
      {{dropTargetForElements
        canDrop=this.canDropColumn
        getIsSticky=this.getIsSticky
        getData=this.getColumnTargetData
        onDragEnter=this.onColumnOver
        onDrag=this.onColumnOver
        onDragLeave=this.setIdle
        onDrop=this.setIdle
      }}
    >
      {{! This element takes up the same visual space as the column.
          We are using a separate element so we can have two drop targets
          that take up the same visual space (one for cards, one for columns) }}
      <div
        class="board-column__stack"
        {{dropTargetForElements
          getData=this.getCardTargetData
          canDrop=this.canDropCard
          getIsSticky=this.getIsSticky
          onDragEnter=this.setCardOver
          onDragLeave=this.setIdle
          onDragStart=this.setCardOver
          onDrop=this.setIdle
        }}
      >
        <div class="board-column__stack {{if this.isDragging 'is-dragging'}}">
          <div class="board-column__header" data-testid="column-header-{{this.columnId}}" {{this.setHeader}}>
            <span class="board-heading-xxsmall" data-testid="column-header-title-{{this.columnId}}">{{@column.title}}</span>
            <DropdownMenu as |dd|>
              <IconButton @label="Actions" @appearance="subtle" @spacing="compact" {{dd.trigger}}>
                <Icon @name="show-more-horizontal" @size="small" />
              </IconButton>
              <dd.Menu>
                <ColumnMenuItems @column={{@column}} @board={{@board}} @Item={{dd.Item}} />
              </dd.Menu>
            </DropdownMenu>
          </div>
          <div class="board-column__scroll" {{autoScrollForElements canScroll=this.canScroll}}>
            <div class="board-column__cards">
              {{#each @column.items key="userId" as |item|}}
                <Card @item={{item}} @column={{@column}} @board={{@board}} />
              {{/each}}
            </div>
          </div>
        </div>
      </div>
      {{#if this.columnOverEdge}}
        <DropIndicator @edge={{this.columnOverEdge}} @gap="var(--ds-space-200)" />
      {{/if}}
    </div>
    {{#if this.safariPreviewContainer}}
      {{#in-element this.safariPreviewContainer insertBefore=null}}
        <div class="board-column__header board-column-safari-preview">
          <span class="board-heading-xxsmall">{{@column.title}}</span>
        </div>
      {{/in-element}}
    {{/if}}
  </template>
}

/* ------------------------------------------------------------------------------------------------
 * Board (`board.vr.ap.tsx`, `examples/pieces/board/board.tsx`)
 * ---------------------------------------------------------------------------------------------- */

export default class BoardExample extends Component {
  @tracked data: BoardState = { ...getBasicData(), lastOperation: null };
  registry = createRegistry();
  instanceId = Symbol('instance-id');

  constructor(owner: Owner, args: object) {
    super(owner, args);

    autoScrollWindowForElements(this, {
      canScroll: ({ source }) => source.data['instanceId'] === this.instanceId,
    });

    monitorForElements(this, {
      canMonitor: ({ source }) => source.data['instanceId'] === this.instanceId,
      onDrop: (args) => this.onDrop(args),
    });

    registerDestructor(this, () => liveRegion.cleanup());
  }

  get columns(): ColumnType[] {
    const { columnMap, orderedColumnIds } = this.data;
    return orderedColumnIds.map((columnId) => columnMap[columnId]!);
  }

  /** Commits a new state, then takes the post move actions once it has rendered. */
  update(data: BoardState) {
    this.data = data;
    const { lastOperation } = data;
    if (lastOperation) schedule('afterRender', () => this.afterOperation(lastOperation));
  }

  afterOperation({ outcome, trigger }: Operation) {
    if (outcome.type === 'column-reorder') {
      const { startIndex, finishIndex } = outcome;

      const { columnMap, orderedColumnIds } = this.data;
      const sourceColumn = columnMap[orderedColumnIds[finishIndex]!]!;

      const entry = this.registry.getColumn(sourceColumn.columnId);
      if (entry) triggerPostMoveFlash(entry.element);

      liveRegion.announce(
        `You've moved ${sourceColumn.title} from position ${
          startIndex + 1
        } to position ${finishIndex + 1} of ${orderedColumnIds.length}.`,
      );

      return;
    }

    if (outcome.type === 'card-reorder') {
      const { columnId, startIndex, finishIndex } = outcome;

      const { columnMap } = this.data;
      const column = columnMap[columnId]!;
      const item = column.items[finishIndex]!;

      const entry = this.registry.getCard(item.userId);
      if (entry) triggerPostMoveFlash(entry.element);

      if (trigger !== 'keyboard') {
        return;
      }

      liveRegion.announce(
        `You've moved ${item.name} from position ${
          startIndex + 1
        } to position ${finishIndex + 1} of ${column.items.length} in the ${column.title} column.`,
      );

      return;
    }

    if (outcome.type === 'card-move') {
      const { finishColumnId, itemIndexInStartColumn, itemIndexInFinishColumn } = outcome;

      const destinationColumn = this.data.columnMap[finishColumnId]!;
      const item = destinationColumn.items[itemIndexInFinishColumn]!;

      const finishPosition =
        typeof itemIndexInFinishColumn === 'number' ? itemIndexInFinishColumn + 1 : destinationColumn.items.length;

      const entry = this.registry.getCard(item.userId);
      if (entry) triggerPostMoveFlash(entry.element);

      if (trigger !== 'keyboard') {
        return;
      }

      liveRegion.announce(
        `You've moved ${item.name} from position ${
          itemIndexInStartColumn + 1
        } to position ${finishPosition} in the ${destinationColumn.title} column.`,
      );

      /**
       * Because the card has moved column, it will have remounted.
       * This means we need to manually restore focus to it.
       */
      entry?.actionMenuTrigger.focus();

      return;
    }
  }

  getColumns = () => this.columns;

  reorderColumn = ({
    startIndex,
    finishIndex,
    trigger = 'keyboard',
  }: {
    startIndex: number;
    finishIndex: number;
    trigger?: Trigger;
  }) => {
    const data = this.data;
    const outcome: Outcome = {
      type: 'column-reorder',
      columnId: data.orderedColumnIds[startIndex]!,
      startIndex,
      finishIndex,
    };

    this.update({
      ...data,
      orderedColumnIds: reorder({ list: data.orderedColumnIds, startIndex, finishIndex }),
      lastOperation: { outcome, trigger },
    });
  };

  reorderCard = ({
    columnId,
    startIndex,
    finishIndex,
    trigger = 'keyboard',
  }: {
    columnId: string;
    startIndex: number;
    finishIndex: number;
    trigger?: Trigger;
  }) => {
    const data = this.data;
    const sourceColumn = data.columnMap[columnId]!;
    const updatedItems = reorder({ list: sourceColumn.items, startIndex, finishIndex });

    const updatedSourceColumn: ColumnType = { ...sourceColumn, items: updatedItems };

    const updatedMap: ColumnMap = { ...data.columnMap, [columnId]: updatedSourceColumn };

    const outcome: Outcome = { type: 'card-reorder', columnId, startIndex, finishIndex };

    this.update({ ...data, columnMap: updatedMap, lastOperation: { trigger, outcome } });
  };

  moveCard = ({
    startColumnId,
    finishColumnId,
    itemIndexInStartColumn,
    itemIndexInFinishColumn,
    trigger = 'keyboard',
  }: {
    startColumnId: string;
    finishColumnId: string;
    itemIndexInStartColumn: number;
    itemIndexInFinishColumn?: number;
    trigger?: Trigger;
  }) => {
    // invalid cross column movement
    if (startColumnId === finishColumnId) {
      return;
    }
    const data = this.data;
    const sourceColumn = data.columnMap[startColumnId]!;
    const destinationColumn = data.columnMap[finishColumnId]!;
    const item: Person = sourceColumn.items[itemIndexInStartColumn]!;

    const destinationItems = Array.from(destinationColumn.items);
    // Going into the first position if no index is provided
    const newIndexInDestination = itemIndexInFinishColumn ?? 0;
    destinationItems.splice(newIndexInDestination, 0, item);

    const updatedMap = {
      ...data.columnMap,
      [startColumnId]: { ...sourceColumn, items: sourceColumn.items.filter((i) => i.userId !== item.userId) },
      [finishColumnId]: { ...destinationColumn, items: destinationItems },
    };

    const outcome: Outcome = {
      type: 'card-move',
      finishColumnId,
      itemIndexInStartColumn,
      itemIndexInFinishColumn: newIndexInDestination,
    };

    this.update({ ...data, columnMap: updatedMap, lastOperation: { outcome, trigger } });
  };

  onDrop({ location, source }: { location: DragLocationHistory; source: ElementDragPayload }) {
    const data = this.data;
    // didn't drop on anything
    if (!location.current.dropTargets.length) {
      return;
    }
    // need to handle drop

    // 1. remove element from original position
    // 2. move to new position

    if (source.data['type'] === 'column') {
      const startIndex: number = data.orderedColumnIds.findIndex((columnId) => columnId === source.data['columnId']);

      const target = location.current.dropTargets[0]!;
      const indexOfTarget: number = data.orderedColumnIds.findIndex((id) => id === target.data['columnId']);
      const closestEdgeOfTarget: Edge | null = extractClosestEdge(target.data);

      const finishIndex = getReorderDestinationIndex({
        startIndex,
        indexOfTarget,
        closestEdgeOfTarget,
        axis: 'horizontal',
      });

      this.reorderColumn({ startIndex, finishIndex, trigger: 'pointer' });
    }
    // Dragging a card
    if (source.data['type'] === 'card') {
      const itemId = source.data['itemId'];
      if (typeof itemId !== 'string') return;
      // TODO: these lines not needed if item has columnId on it
      const [, startColumnRecord] = location.initial.dropTargets;
      const sourceId = startColumnRecord?.data['columnId'];
      if (typeof sourceId !== 'string') return;
      const sourceColumn = data.columnMap[sourceId]!;
      const itemIndex = sourceColumn.items.findIndex((item) => item.userId === itemId);

      if (location.current.dropTargets.length === 1) {
        const [destinationColumnRecord] = location.current.dropTargets;
        const destinationId = destinationColumnRecord!.data['columnId'];
        if (typeof destinationId !== 'string') return;
        const destinationColumn = data.columnMap[destinationId];
        if (!destinationColumn) return;

        // reordering in same column
        if (sourceColumn === destinationColumn) {
          const destinationIndex = getReorderDestinationIndex({
            startIndex: itemIndex,
            indexOfTarget: sourceColumn.items.length - 1,
            closestEdgeOfTarget: null,
            axis: 'vertical',
          });
          this.reorderCard({
            columnId: sourceColumn.columnId,
            startIndex: itemIndex,
            finishIndex: destinationIndex,
            trigger: 'pointer',
          });
          return;
        }

        // moving to a new column
        this.moveCard({
          itemIndexInStartColumn: itemIndex,
          startColumnId: sourceColumn.columnId,
          finishColumnId: destinationColumn.columnId,
          trigger: 'pointer',
        });
        return;
      }

      // dropping in a column (relative to a card)
      if (location.current.dropTargets.length === 2) {
        const [destinationCardRecord, destinationColumnRecord] = location.current.dropTargets;
        const destinationColumnId = destinationColumnRecord!.data['columnId'];
        if (typeof destinationColumnId !== 'string') return;
        const destinationColumn = data.columnMap[destinationColumnId]!;

        const indexOfTarget = destinationColumn.items.findIndex(
          (item) => item.userId === destinationCardRecord!.data['itemId'],
        );
        const closestEdgeOfTarget: Edge | null = extractClosestEdge(destinationCardRecord!.data);

        // case 1: ordering in the same column
        if (sourceColumn === destinationColumn) {
          const destinationIndex = getReorderDestinationIndex({
            startIndex: itemIndex,
            indexOfTarget,
            closestEdgeOfTarget,
            axis: 'vertical',
          });
          this.reorderCard({
            columnId: sourceColumn.columnId,
            startIndex: itemIndex,
            finishIndex: destinationIndex,
            trigger: 'pointer',
          });
          return;
        }

        // case 2: moving into a new column relative to a card

        const destinationIndex = closestEdgeOfTarget === 'bottom' ? indexOfTarget + 1 : indexOfTarget;

        this.moveCard({
          itemIndexInStartColumn: itemIndex,
          startColumnId: sourceColumn.columnId,
          finishColumnId: destinationColumn.columnId,
          itemIndexInFinishColumn: destinationIndex,
          trigger: 'pointer',
        });
      }
    }
  }

  context: BoardContextValue = {
    getColumns: this.getColumns,
    reorderColumn: (args) => this.reorderColumn(args),
    reorderCard: (args) => this.reorderCard(args),
    moveCard: (args) => this.moveCard(args),
    registerCard: this.registry.registerCard,
    registerColumn: this.registry.registerColumn,
    instanceId: this.instanceId,
  };

  <template>
    <div class="board">
      {{#each this.columns key="columnId" as |column|}}
        <Column @column={{column}} @board={{this.context}} />
      {{/each}}
    </div>
  </template>
}
