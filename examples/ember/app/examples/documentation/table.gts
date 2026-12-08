/**
 * Port of `documentation/examples/table.vr.ap.tsx` (+ `pieces/table/*`), Pragmatic drag and drop's
 * "Table" example: reorder rows (drag handle or its menu), reorder columns (drag a header by its
 * handle onto a full-height column drop target, or use its menu), and resize columns (the handle
 * between two headers). The table scrolls (with auto-scroll for row drags), its header is sticky,
 * and a column drag previews the column's visible items.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { registerDestructor } from '@ember/destroyable';
import { schedule } from '@ember/runloop';
import { modifier } from 'ember-modifier';
import type Owner from '@ember/owner';
import type { TOC } from '@ember/component/template-only';
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
  type ElementDropTargetEventBasePayload,
  type ElementEventBasePayload,
} from 'ember-pragmatic-dnd';
import { autoScrollForElements } from 'ember-pragmatic-dnd/auto-scroll/element';
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
import { DragHandleButton } from 'ember-pragmatic-dnd/accessibility/drag-handle-button';
import { triggerPostMoveFlash } from '@atlaskit/pragmatic-drag-and-drop-flourish/trigger-post-move-flash';
import type { Edge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge';
import { attachClosestEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge/attach-closest-edge';
import { extractClosestEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge/extract-closest-edge';
import { getReorderDestinationIndex } from '@atlaskit/pragmatic-drag-and-drop-hitbox/util/get-reorder-destination-index';
import { disableNativeDragPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/disable-native-drag-preview';
import { pointerOutsideOfPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/pointer-outside-of-preview';
import { preventUnhandled } from '@atlaskit/pragmatic-drag-and-drop/utils/prevent-unhandled';
import { reorder } from '@atlaskit/pragmatic-drag-and-drop/utils/reorder';
import { setCustomNativeDragPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/set-custom-native-drag-preview';
import { getPerson, type Person } from '#app/lib/data/people/index.ts';
import DropdownMenu from '#app/lib/ui/dropdown-menu.gts';
import { DropdownItemGroup } from '#app/lib/ui/dropdown-item-group.gts';
import { Avatar, Lozenge } from '#app/lib/ui/misc.gts';
import './table.css';

export const meta = { title: 'Table', upstream: 'documentation/examples/table.vr.ap.tsx' };

/* -------------------------------------------------------------------------------------------------
 * pieces/table/types.ts, constants.tsx, data.ts
 * ---------------------------------------------------------------------------------------------- */

type Status = 'todo' | 'in-progress' | 'done';

type Item = { id: string; status: Status; description: string; assignee: Person };

type Property = keyof Item;

type ReorderFunction = (args: { startIndex: number; indexOfTarget: number; closestEdgeOfTarget?: Edge | null }) => void;

/** The smallest width a column can be resized to */
const minColumnWidth = 200;

const statuses: Status[] = ['todo', 'in-progress', 'done'];

/**
 * Create a set of values that appears to be random, but are predictable based on a seed.
 * Using a simple approach as this is just for a demo
 */
function getStableValues({ seed, min, max, length }: { seed: number; min: number; max: number; length: number }) {
  const range = max - min + 1;
  return Array.from({ length }, (_, index) => {
    // Each new integer provided to Math.sin(integer) gives a fairly different result.
    const value = Math.abs(Math.sin(seed + index));
    return Math.floor(value * range) + min;
  });
}

function getItems({ amount }: { amount: number }): Item[] {
  const statusIndexes = getStableValues({ seed: 3, min: 0, max: statuses.length - 1, length: amount });
  return Array.from({ length: amount }, (_, index) => {
    const id = `id:${index}`;
    return {
      id,
      description: `Generated description [${id}]`,
      status: statuses[statusIndexes[index]!]!,
      assignee: getPerson(),
    };
  });
}

/* -------------------------------------------------------------------------------------------------
 * pieces/table/render-pieces.tsx
 * ---------------------------------------------------------------------------------------------- */

const propertyMap: { [key in Property]: string } = {
  id: 'Id',
  description: 'Description',
  status: 'Status',
  assignee: 'Assignee',
};

const getProperty = (value: Property): string => propertyMap[value];

const statusMap: { [key in Status]: { appearance: string; label: string } } = {
  todo: { appearance: 'discovery', label: 'Todo' },
  'in-progress': { appearance: 'information', label: 'In Progress' },
  done: { appearance: 'success', label: 'Done' },
};

const eq = (a: unknown, b: unknown) => a === b;
const status = (item: Item) => statusMap[item.status];
const text = (item: Item, property: Property) => {
  const value = item[property];
  return typeof value === 'string' ? value : '';
};

const Field: TOC<{ Args: { item: Item; property: Property } }> = <template>
  {{#if (eq @property "status")}}
    {{#let (status @item) as |s|}}<Lozenge @appearance={{s.appearance}}>{{s.label}}</Lozenge>{{/let}}
  {{else if (eq @property "assignee")}}
    <span class="table-assignee">
      <span class="table-no-pointer-events"><Avatar @src={{@item.assignee.avatarUrl}} @size="small" /></span>
      <span>{{@item.assignee.name}}</span>
    </span>
  {{else}}
    {{text @item @property}}
  {{/if}}
</template>;

/* -------------------------------------------------------------------------------------------------
 * pieces/table/table-context.ts
 * ---------------------------------------------------------------------------------------------- */

type ItemRegistration = { item: Item; element: HTMLElement; index: number };

interface TableContext {
  getItemsForColumnPreview: () => { items: Item[]; isMoreItems: boolean };
  reorderColumn: ReorderFunction;
  reorderItem: ReorderFunction;
  register: (registration: ItemRegistration) => () => void;
  instanceId: symbol;
}

/* -------------------------------------------------------------------------------------------------
 * pieces/table/menu-button.tsx
 * ---------------------------------------------------------------------------------------------- */

/**
 * The drag handle of a row or a column header, which is also the trigger of a menu with the
 * keyboard alternatives to dragging. `@onHandle` receives the handle element (upstream: a ref).
 */
const MenuButton: TOC<{
  Args: {
    kind: 'row' | 'column';
    onHandle: (element: HTMLElement, installed: boolean) => void;
    previousLabel: string;
    nextLabel: string;
    isFirst: boolean;
    isLast: boolean;
    onPrevious: () => void;
    onNext: () => void;
  };
}> = <template>
  <div class="table-menu-button table-menu-button--{{@kind}}">
    <DropdownMenu as |dd|>
      <DragHandleButton @label="Reorder" {{dd.trigger}} {{handleRef @onHandle}} />
      <dd.Menu>
        <DropdownItemGroup>
          <dd.Item @isDisabled={{@isFirst}} @onClick={{@onPrevious}}>{{@previousLabel}}</dd.Item>
          <dd.Item @isDisabled={{@isLast}} @onClick={{@onNext}}>{{@nextLabel}}</dd.Item>
        </DropdownItemGroup>
      </dd.Menu>
    </DropdownMenu>
  </div>
</template>;

const handleRef = modifier(
  (element: HTMLElement, [onHandle]: [(element: HTMLElement, installed: boolean) => void]) => {
    onHandle(element, true);
    return () => onHandle(element, false);
  },
);

/* -------------------------------------------------------------------------------------------------
 * pieces/table/row.tsx
 * ---------------------------------------------------------------------------------------------- */

type RowState = { type: 'idle' } | { type: 'preview'; container: HTMLElement } | { type: 'is-over'; closestEdge: Edge | null };

const idle = { type: 'idle' } as const;

/**
 * Upstream re-runs `draggable()` when the columns change, as the drag handle (rendered in the
 * first column) changes. `{{draggable}}` reads `dragHandle` when a drag starts, so tracking the
 * current handle is enough.
 */
class Row extends Component<{
  Args: { item: Item; index: number; properties: Property[]; amountOfRows: number; table: TableContext };
}> {
  @tracked state: RowState = idle;
  @tracked dragHandle: HTMLElement | null = null;

  register = modifier((element: HTMLElement, [item, index]: [Item, number]) =>
    this.args.table.register({ item, element, index }),
  );

  setHandle = (element: HTMLElement, installed: boolean) => {
    // a new handle (columns reordered) may be installed before the old one is removed
    if (installed) this.dragHandle = element;
    else if (this.dragHandle === element) this.dragHandle = null;
  };

  get previewContainer(): HTMLElement | null {
    return this.state.type === 'preview' ? this.state.container : null;
  }

  get closestEdge(): Edge | null {
    return this.state.type === 'is-over' ? this.state.closestEdge : null;
  }

  getInitialData = () => ({
    type: 'item-row',
    item: this.args.item,
    index: this.args.index,
    instanceId: this.args.table.instanceId,
  });

  onGenerateDragPreview = ({ nativeSetDragImage }: { nativeSetDragImage: DataTransfer['setDragImage'] | null }) => {
    // We need to make sure that the element not obfuscated by the sticky header
    setCustomNativeDragPreview({
      getOffset: pointerOutsideOfPreview({ x: 'var(--ds-space-250, 20px)', y: 'var(--ds-space-250, 20px)' }),
      render: ({ container }) => {
        this.state = { type: 'preview', container };
        return () => {
          this.state = idle;
        };
      },
      nativeSetDragImage,
    });
  };

  canDrop = ({ source }: { source: { data: Record<string | symbol, unknown> } }) =>
    source.data['instanceId'] === this.args.table.instanceId &&
    source.data['type'] === 'item-row' &&
    source.data['item'] !== this.args.item;

  getData = ({ input, element }: { input: Parameters<typeof attachClosestEdge>[1]['input']; element: Element }) =>
    attachClosestEdge({ item: this.args.item, index: this.args.index }, { input, element, allowedEdges: ['top', 'bottom'] });

  onDragEnter = ({ self }: ElementDropTargetEventBasePayload) => {
    this.state = { type: 'is-over', closestEdge: extractClosestEdge(self.data) };
  };

  onDrag = ({ self }: ElementDropTargetEventBasePayload) => {
    const closestEdge = extractClosestEdge(self.data);
    // only update state if the `closestEdge` changes
    if (this.state.type !== 'is-over' || this.state.closestEdge === closestEdge) return;
    this.state = { type: 'is-over', closestEdge };
  };

  onLeave = () => {
    this.state = idle;
  };

  moveUp = () => this.args.table.reorderItem({ startIndex: this.args.index, indexOfTarget: this.args.index - 1 });
  moveDown = () => this.args.table.reorderItem({ startIndex: this.args.index, indexOfTarget: this.args.index + 1 });

  get isFirstRow() {
    return this.args.index === 0;
  }
  get isLastRow() {
    return this.args.index === this.args.amountOfRows - 1;
  }

  <template>
    <tr
      class="table-row"
      data-testid="table-row-{{@item.id}}"
      {{this.register @item @index}}
      {{draggable
        dragHandle=this.dragHandle
        getInitialData=this.getInitialData
        onGenerateDragPreview=this.onGenerateDragPreview
      }}
      {{dropTargetForElements
        canDrop=this.canDrop
        getData=this.getData
        onDragEnter=this.onDragEnter
        onDrag=this.onDrag
        onDragLeave=this.onLeave
        onDrop=this.onLeave
      }}
    >
      {{#each @properties key="@identity" as |property columnIndex|}}
        <td class="table-text-overflow">
          {{! Rendering this in only the first column of each row }}
          {{#if (eq columnIndex 0)}}
            <MenuButton
              @kind="row"
              @onHandle={{this.setHandle}}
              @previousLabel="Move up"
              @nextLabel="Move down"
              @isFirst={{this.isFirstRow}}
              @isLast={{this.isLastRow}}
              @onPrevious={{this.moveUp}}
              @onNext={{this.moveDown}}
            />
          {{/if}}
          <Field @item={{@item}} @property={{property}} />
          {{#if this.closestEdge}}
            <DropIndicator @edge={{this.closestEdge}} @type="no-terminal" />
          {{/if}}
        </td>
      {{/each}}
    </tr>
    {{#if this.previewContainer}}
      {{#in-element this.previewContainer insertBefore=null}}
        <div class="table-row-preview">
          {{#each @properties as |property|}}
            <div class="table-text-overflow table-row-preview__item"><Field @item={{@item}} @property={{property}} /></div>
          {{/each}}
        </div>
      {{/in-element}}
    {{/if}}
  </template>
}

/* -------------------------------------------------------------------------------------------------
 * pieces/table/table-header.tsx
 * ---------------------------------------------------------------------------------------------- */

type HeaderState =
  | { type: 'idle' }
  | { type: 'preview'; container: HTMLElement }
  | { type: 'dragging' }
  | { type: 'drop-target'; closestEdge: Edge | null }
  | {
      type: 'resizing';
      initialWidth: number;
      tableWidth: number;
      nextHeaderInitialWidth: number;
      nextHeader: HTMLElement;
      maxWidth: number;
    };

const idleState: HeaderState = { type: 'idle' };
const draggingState: HeaderState = { type: 'dragging' };

type ColumnType = 'first-of-many' | 'middle-of-many' | 'last-of-many' | 'only-column';

function getColumnType({ index, amountOfHeaders }: { index: number; amountOfHeaders: number }): ColumnType {
  if (amountOfHeaders === 1) return 'only-column';
  if (index === 0) return 'first-of-many';
  if (index === amountOfHeaders - 1) return 'last-of-many';
  return 'middle-of-many';
}

function clamp({ value, min, max }: { value: number; min: number; max: number }) {
  return Math.max(min, Math.min(value, max));
}

class TableHeader extends Component<{
  Args: { property: Property; index: number; amountOfHeaders: number; table: TableContext };
}> {
  @tracked state: HeaderState = idleState;
  @tracked dragHandle: HTMLElement | null = null;
  header: HTMLElement | null = null;

  constructor(owner: Owner, args: TableHeader['args']) {
    super(owner, args);
    // detect whether we should show a full height drop target
    monitorForElements(this, {
      canMonitor: ({ source }) =>
        source.data['instanceId'] === this.args.table.instanceId &&
        source.data['type'] === 'table-header' &&
        source.data['property'] !== this.args.property,
      onDragStart: () => {
        this.state = { type: 'drop-target', closestEdge: null };
      },
      onDrop: () => {
        this.state = idleState;
      },
    });
  }

  get columnType(): ColumnType {
    return getColumnType({ index: this.args.index, amountOfHeaders: this.args.amountOfHeaders });
  }

  get label() {
    return getProperty(this.args.property);
  }

  get isDragging() {
    return this.state.type === 'dragging';
  }

  get isResizing() {
    return this.state.type === 'resizing';
  }

  get renderResizeHandle(): boolean {
    const { type } = this.state;
    const { columnType } = this;
    return (type === 'idle' || type === 'resizing') && (columnType === 'first-of-many' || columnType === 'middle-of-many');
  }

  get renderDropTarget(): boolean {
    return this.state.type === 'drop-target' && this.columnType !== 'only-column';
  }

  get closestEdge(): Edge | null {
    return this.state.type === 'drop-target' ? this.state.closestEdge : null;
  }

  get previewContainer(): HTMLElement | null {
    return this.state.type === 'preview' ? this.state.container : null;
  }

  get previewItems() {
    return this.args.table.getItemsForColumnPreview();
  }

  setHeader = modifier((element: HTMLElement) => {
    this.header = element;
  });

  setHandle = (element: HTMLElement, installed: boolean) => {
    // a new handle (columns reordered) may be installed before the old one is removed
    if (installed) this.dragHandle = element;
    else if (this.dragHandle === element) this.dragHandle = null;
  };

  // Creating a drop target to power reordering the column headers. The drop target only exists
  // (it is rendered) once a drag starts, and is the full height of the table, so that the user can
  // reorder the column anywhere on the edge of the column
  getDropTargetData = ({ input, element }: { input: Parameters<typeof attachClosestEdge>[1]['input']; element: Element }) =>
    attachClosestEdge(
      { property: this.args.property, index: this.args.index },
      { input, element, allowedEdges: ['left', 'right'] },
    );

  canDrop = ({ source }: { source: { data: Record<string | symbol, unknown> } }) =>
    source.data['instanceId'] === this.args.table.instanceId &&
    source.data['type'] === 'table-header' &&
    source.data['property'] !== this.args.property;

  onDropTargetDrag = ({ self }: ElementDropTargetEventBasePayload) => {
    // only update the state if the closestEdge has changed
    const closestEdge = extractClosestEdge(self.data);
    if (this.state.type === 'drop-target' && this.state.closestEdge === closestEdge) return;
    this.state = { type: 'drop-target', closestEdge };
  };

  onDropTargetLeave = () => {
    this.state = { type: 'drop-target', closestEdge: null };
  };

  onDropTargetDrop = () => {
    this.state = idleState;
  };

  // Setting up the draggable header
  getInitialData = () => ({
    type: 'table-header',
    property: this.args.property,
    index: this.args.index,
    instanceId: this.args.table.instanceId,
  });

  onGenerateDragPreview = ({ nativeSetDragImage }: { nativeSetDragImage: DataTransfer['setDragImage'] | null }) => {
    setCustomNativeDragPreview({
      getOffset: pointerOutsideOfPreview({ x: '18px', y: '18px' }),
      render: ({ container }) => {
        // Cause a re-render to render the preview into the container synchronously
        this.state = { type: 'preview', container };
        // In our cleanup function: remove the preview
        return () => {
          this.state = draggingState;
        };
      },
      nativeSetDragImage,
    });
  };

  onDragStart = () => {
    this.state = draggingState;
  };

  onDrop = () => {
    this.state = idleState;
  };

  // Setting up the draggable resize handle
  // How resizing works:
  // 1. change the size of the column header being dragged
  // 2. we change the _next_ column header by the opposite amount
  getResizeData = () => ({
    type: 'column-resize',
    property: this.args.property,
    index: this.args.index,
    instanceId: this.args.table.instanceId,
  });

  onResizeStart = ({ nativeSetDragImage }: { nativeSetDragImage: DataTransfer['setDragImage'] | null }) => {
    disableNativeDragPreview({ nativeSetDragImage });
    preventUnhandled.start();

    const header = this.header;
    if (!header) return;
    const initialWidth = header.getBoundingClientRect().width;
    const nextHeader = header.nextElementSibling;
    if (!(nextHeader instanceof HTMLElement)) return;
    const nextHeaderInitialWidth = nextHeader.getBoundingClientRect().width;
    const table = header.closest('table');
    if (!table) return;
    const tableWidth = table.getBoundingClientRect().width;

    // We cannot let `nextHeader` get smaller than `minColumnWidth`
    const maxWidth = initialWidth + nextHeaderInitialWidth - minColumnWidth;

    this.state = { type: 'resizing', initialWidth, tableWidth, nextHeaderInitialWidth, nextHeader, maxWidth };
  };

  onResize = ({ location }: ElementEventBasePayload) => {
    const { state, header } = this;
    if (state.type !== 'resizing' || !header) return;
    const diffX = location.current.input.clientX - location.initial.input.clientX;
    const { initialWidth, nextHeaderInitialWidth, nextHeader, maxWidth } = state;

    // Set the width of our header being resized
    const proposedWidth = clamp({ value: initialWidth + diffX, min: minColumnWidth, max: maxWidth });
    header.style.setProperty('--local-resizing-width', `${proposedWidth}px`);

    // How much did the width of the header actually change?
    const actualDiff = proposedWidth - initialWidth;

    // Now we need to make the opposite change to the next header
    // Example: we have two columns A and B. If A is resizing to get larger, B needs to get smaller
    nextHeader.style.setProperty('--local-resizing-width', `${nextHeaderInitialWidth - actualDiff}px`);
  };

  onResizeDrop = () => {
    preventUnhandled.stop();
    this.state = idleState;
  };

  moveLeft = () =>
    this.args.table.reorderColumn({ startIndex: this.args.index, indexOfTarget: this.args.index - 1 });
  moveRight = () =>
    this.args.table.reorderColumn({ startIndex: this.args.index, indexOfTarget: this.args.index + 1 });

  get isFirstColumn() {
    return this.args.index === 0;
  }
  get isLastColumn() {
    return this.args.index === this.args.amountOfHeaders - 1;
  }

  <template>
    <th
      class="table-th {{if this.isDragging 'table-th--dragging'}}"
      data-testid="table-header-{{@property}}"
      {{this.setHeader}}
      {{draggable
        dragHandle=this.dragHandle
        getInitialData=this.getInitialData
        onGenerateDragPreview=this.onGenerateDragPreview
        onDragStart=this.onDragStart
        onDrop=this.onDrop
      }}
    >
      {{this.label}}

      <MenuButton
        @kind="column"
        @onHandle={{this.setHandle}}
        @previousLabel="Move left"
        @nextLabel="Move right"
        @isFirst={{this.isFirstColumn}}
        @isLast={{this.isLastColumn}}
        @onPrevious={{this.moveLeft}}
        @onNext={{this.moveRight}}
      />

      {{! Resizer }}
      {{#if this.renderResizeHandle}}
        <div
          class="table-resizer {{if this.isResizing 'table-resizer--resizing'}}"
          data-testid="table-resizer-{{@property}}"
          {{draggable
            getInitialData=this.getResizeData
            onGenerateDragPreview=this.onResizeStart
            onDrag=this.onResize
            onDrop=this.onResizeDrop
          }}
        ></div>
      {{/if}}

      {{! DropTarget }}
      {{#if this.renderDropTarget}}
        <div
          class="table-column-drop-target table-column-drop-target--{{this.columnType}}"
          {{dropTargetForElements
            getData=this.getDropTargetData
            canDrop=this.canDrop
            onDrag=this.onDropTargetDrag
            onDragLeave=this.onDropTargetLeave
            onDrop=this.onDropTargetDrop
          }}
        >
          {{#if this.closestEdge}}
            <DropIndicator @edge={{this.closestEdge}} @type="no-terminal" />
          {{/if}}
        </div>
      {{/if}}
    </th>
    {{#if this.previewContainer}}
      {{#in-element this.previewContainer insertBefore=null}}
        {{#let this.previewItems as |preview|}}
          <div class="table-column-preview">
            <div class="table-column-preview__header">{{this.label}}</div>
            {{#each preview.items key="id" as |item|}}
              <div><Field @item={{item}} @property={{@property}} /></div>
            {{/each}}
            {{! Only show "+ more" if there are actually more items }}
            {{#if preview.isMoreItems}}<em>+ more</em>{{/if}}
          </div>
        {{/let}}
      {{/in-element}}
    {{/if}}
  </template>
}

/* -------------------------------------------------------------------------------------------------
 * table.vr.ap.tsx
 * ---------------------------------------------------------------------------------------------- */

function extractIndex(data: Record<string | symbol, unknown>): number | null {
  const { index } = data;
  return typeof index === 'number' ? index : null;
}

type Operation = { type: 'row-reorder'; currentIndex: number } | { type: 'column-reorder'; currentIndex: number };

const canScroll = ({ source }: { source: { data: Record<string | symbol, unknown> } }) =>
  source.data['type'] === 'item-row';

export default class Table extends Component {
  // Data
  @tracked items: Item[] = getItems({ amount: 20 });
  @tracked columns: Property[] = ['status', 'description', 'assignee'];
  instanceId = Symbol('instance-id');

  // Elements
  table: HTMLTableElement | null = null;
  elementMap = new Map<number, HTMLElement>();

  // Keeping track of visible items
  observer: IntersectionObserver | null = null;
  visibleItemIndexSet = new Set<number>();
  registrations = new Map<Element, ItemRegistration>();

  constructor(owner: Owner, args: object) {
    super(owner, args);
    monitorForElements(this, {
      canMonitor: ({ source }) => source.data['instanceId'] === this.instanceId,
      onDrop: ({ location, source }) => {
        // Only checking the inner-most drop target.
        const destination = location.current.dropTargets[0];
        if (!destination) return;
        const startIndex = extractIndex(source.data);
        const indexOfTarget = extractIndex(destination.data);
        if (startIndex === null || indexOfTarget === null) return;
        const closestEdgeOfTarget = extractClosestEdge(destination.data);
        if (source.data['type'] === 'item-row') {
          this.reorderItem({ startIndex, indexOfTarget, closestEdgeOfTarget });
          return;
        }
        if (source.data['type'] === 'table-header') {
          this.reorderColumn({ startIndex, indexOfTarget, closestEdgeOfTarget });
        }
      },
    });
    registerDestructor(this, () => this.observer?.disconnect());
  }

  /** Once a move is finished: flash the moved row or column (after the re-render). */
  afterOperation(operation: Operation) {
    schedule('afterRender', () => {
      if (operation.type === 'row-reorder') {
        const element = this.elementMap.get(operation.currentIndex);
        if (element) triggerPostMoveFlash(element);
        return;
      }
      const column = this.table?.querySelector<HTMLElement>(`col:nth-of-type(${operation.currentIndex + 1})`);
      if (column) triggerPostMoveFlash(column);
    });
  }

  reorderItem: ReorderFunction = ({ startIndex, indexOfTarget, closestEdgeOfTarget = null }) => {
    const finishIndex = getReorderDestinationIndex({ axis: 'vertical', startIndex, indexOfTarget, closestEdgeOfTarget });
    this.items = reorder({ list: this.items, startIndex, finishIndex });
    this.afterOperation({ type: 'row-reorder', currentIndex: finishIndex });
  };

  reorderColumn: ReorderFunction = ({ startIndex, indexOfTarget, closestEdgeOfTarget = null }) => {
    const finishIndex = getReorderDestinationIndex({ axis: 'horizontal', startIndex, indexOfTarget, closestEdgeOfTarget });
    this.columns = reorder({ list: this.columns, startIndex, finishIndex });
    this.afterOperation({ type: 'column-reorder', currentIndex: finishIndex });
  };

  getItemsForColumnPreview = (): { items: Item[]; isMoreItems: boolean } => {
    // Use the first visible index if it is available, otherwise use `0`
    const firstVisibleIndex = Array.from(this.visibleItemIndexSet).sort((a, b) => a - b)[0] ?? 0;
    const items = this.items.slice(firstVisibleIndex, firstVisibleIndex + 10);
    const isMoreItems = this.items.length > items.length;
    return { items, isMoreItems };
  };

  register = (registration: ItemRegistration) => {
    this.registrations.set(registration.element, registration);
    // Rows install before the table's modifiers, so when initially mounting the
    // `IntersectionObserver` will not be ready yet
    this.observer?.observe(registration.element);
    this.elementMap.set(registration.index, registration.element);
    return () => {
      this.registrations.delete(registration.element);
      this.observer?.unobserve(registration.element);
      if (this.elementMap.get(registration.index) === registration.element) {
        this.elementMap.delete(registration.index);
      }
    };
  };

  context: TableContext = {
    getItemsForColumnPreview: () => this.getItemsForColumnPreview(),
    reorderColumn: (args) => this.reorderColumn(args),
    reorderItem: (args) => this.reorderItem(args),
    register: (registration) => this.register(registration),
    instanceId: this.instanceId,
  };

  setupScrollable = modifier((scrollable: HTMLElement) => {
    this.observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          const registration = this.registrations.get(entry.target);
          if (!registration) continue;
          if (entry.isIntersecting) {
            this.visibleItemIndexSet.add(registration.index);
          } else {
            this.visibleItemIndexSet.delete(registration.index);
          }
        }
      },
      {
        // An item is only 'visible' if it would visible below the sticky header
        // rather than using '-40px' could grab the exact height of the header
        rootMargin: '-40px 0px 0px 0px',
        threshold: 0,
        root: scrollable,
      },
    );
    // Rows installed before the observer was ready
    this.registrations.forEach((registration) => this.observer?.observe(registration.element));
    return () => {
      this.observer?.disconnect();
      this.observer = null;
    };
  });

  /**
   * Storing the height of the table in a CSS variable. This is used by our header resizer and
   * drop target. Recomputed when the items (which impact its height) change.
   */
  measureTable = modifier((table: HTMLTableElement, [_items]: [Item[]]) => {
    this.table = table;
    const height = table.getBoundingClientRect().height;
    table.style.setProperty('--table-height', `${height}px`);
  });

  <template>
    <div class="table-scrollable" {{this.setupScrollable}} {{autoScrollForElements canScroll=canScroll}}>
      <table class="table-example" {{this.measureTable this.items}}>
        <colgroup>
          {{#each this.columns key="@identity" as |_property|}}
            <col />
          {{/each}}
        </colgroup>
        <thead class="table-thead">
          <tr>
            {{#each this.columns key="@identity" as |property index|}}
              <TableHeader
                @property={{property}}
                @index={{index}}
                @amountOfHeaders={{this.columns.length}}
                @table={{this.context}}
              />
            {{/each}}
          </tr>
        </thead>
        <tbody>
          {{#each this.items key="id" as |item index|}}
            <Row
              @item={{item}}
              @index={{index}}
              @properties={{this.columns}}
              @amountOfRows={{this.items.length}}
              @table={{this.context}}
            />
          {{/each}}
        </tbody>
      </table>
    </div>
  </template>
}
