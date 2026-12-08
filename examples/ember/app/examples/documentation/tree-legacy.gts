/**
 * Port of `documentation/examples/tree-legacy.tsx` (Pragmatic drag and drop's legacy "Tree"
 * example) and its pieces (`examples/pieces/tree-legacy/*`, `examples/data/tree-legacy.ts`): a
 * tree whose items can be reordered, nested and reparented by dragging, using the `tree-item`
 * hitbox (reorder above / below, make child, reparent) with the item's parent highlighted while
 * an instruction applies. A "Move" dialog in each item's action menu is the accessible alternative
 * to dragging; moves are announced, flashed, and focus returns to the item's menu.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { get } from '@ember/helper';
import { schedule } from '@ember/runloop';
import { htmlSafe } from '@ember/template';
import { registerDestructor } from '@ember/destroyable';
import { modifier } from 'ember-modifier';
import type Owner from '@ember/owner';
import type { TOC } from '@ember/component/template-only';
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
  type ElementDragPayload,
  type ElementDropTargetEventBasePayload,
} from 'ember-pragmatic-dnd';
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/tree-item';
import { triggerPostMoveFlash } from '@atlaskit/pragmatic-drag-and-drop-flourish/trigger-post-move-flash';
import { type Instruction, type ItemMode } from '@atlaskit/pragmatic-drag-and-drop-hitbox/tree-item';
import { attachInstruction } from '@atlaskit/pragmatic-drag-and-drop-hitbox/tree-item/attach-instruction';
import { extractInstruction } from '@atlaskit/pragmatic-drag-and-drop-hitbox/tree-item/extract-instruction';
import * as liveRegion from '@atlaskit/pragmatic-drag-and-drop-live-region';
import { pointerOutsideOfPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/pointer-outside-of-preview';
import { setCustomNativeDragPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/set-custom-native-drag-preview';
import type { DragLocationHistory, Input } from '@atlaskit/pragmatic-drag-and-drop/types';
import DropdownMenu from '#app/lib/ui/dropdown-menu.gts';
import { DropdownItemGroup } from '#app/lib/ui/dropdown-item-group.gts';
import { Button, Icon } from '#app/lib/ui/button.gts';
import { MoveDialog } from '#app/lib/tree/move-dialog.gts';
import {
  getInitialTreeState,
  tree,
  type TreeAction,
  type TreeItem as TreeItemType,
  type TreeState,
  treeStateReducer,
} from '#app/lib/data/tree-legacy.ts';
import './tree.css';

export const meta = { title: 'Tree (legacy)', upstream: 'documentation/examples/tree-legacy.tsx' };

/** `examples/pieces/tree-legacy/constants.ts` (the spec imports it to drag by one level). */
const indentPerLevel = 32;

type CleanupFn = () => void;

/** `examples/pieces/tree-legacy/tree-context.tsx` */
interface TreeContextValue {
  dispatch: (action: TreeAction) => void;
  uniqueContextId: symbol;
  getPathToItem: (itemId: string) => string[];
  getMoveTargets: ({ itemId }: { itemId: string }) => TreeItemType[];
  getChildrenOfItem: (itemId: string) => TreeItemType[];
  registerTreeItem: (args: { itemId: string; element: HTMLElement; actionMenuTrigger: () => HTMLElement | null }) => CleanupFn;
}

type RegistryEntry = { element: HTMLElement; actionMenuTrigger: () => HTMLElement | null };

function createTreeItemRegistry() {
  const registry = new Map<string, RegistryEntry>();

  const registerTreeItem = ({ itemId, element, actionMenuTrigger }: { itemId: string } & RegistryEntry): CleanupFn => {
    const entry = { element, actionMenuTrigger };
    registry.set(itemId, entry);
    return () => {
      // An item moved to another parent is a new component, which may register before the old
      // one is torn down.
      if (registry.get(itemId) === entry) registry.delete(itemId);
    };
  };

  return { registry, registerTreeItem };
}

function delay({ waitMs: timeMs, fn }: { waitMs: number; fn: () => void }): () => void {
  let timeoutId: number | null = window.setTimeout(() => {
    timeoutId = null;
    fn();
  }, timeMs);
  return function cancel() {
    if (timeoutId) {
      window.clearTimeout(timeoutId);
      timeoutId = null;
    }
  };
}

function isSameInstruction(a: Instruction | null, b: Instruction | null): boolean {
  return a === b || JSON.stringify(a) === JSON.stringify(b);
}

function getParentLevelOfInstruction(instruction: Instruction): number {
  if (instruction.type === 'instruction-blocked') {
    return getParentLevelOfInstruction(instruction.desired);
  }
  if (instruction.type === 'reparent') {
    return instruction.desiredLevel - 1;
  }
  return instruction.currentLevel - 1;
}

function getItemMode(item: TreeItemType, index: number, array: TreeItemType[]): ItemMode {
  if (item.children.length && item.isOpen) {
    return 'expanded';
  }

  if (index === array.length - 1) {
    return 'last-in-group';
  }

  return 'standard';
}

/* ------------------------------------------------------------------------------------------------
 * TreeItem (`examples/pieces/tree-legacy/tree-item.tsx`)
 * ---------------------------------------------------------------------------------------------- */

const indentStyle = (level: number) => htmlSafe(`padding-left: ${level * indentPerLevel}px`);

const hasChildren = (item: TreeItemType) => item.children.length > 0;

const ItemIcon: TOC<{ Args: { item: TreeItemType } }> = <template>
  {{#if (hasChildren @item)}}
    <Icon
      @name={{if @item.isOpen "chevron-down" "chevron-right"}}
      @spacing="spacious"
      @size="small"
      @color="var(--ds-icon)"
    />
  {{else}}
    <svg class="tree-child-icon" aria-hidden="true" width="24" height="24" viewBox="0 0 24 24">
      <circle cx="12" cy="12" r="2" />
    </svg>
  {{/if}}
</template>;

class TreeItem extends Component<{
  Args: { item: TreeItemType; level: number; index: number; mode: ItemMode; tree: TreeContextValue };
}> {
  @tracked state: 'idle' | 'dragging' | 'preview' | 'parent-of-instruction' = 'idle';
  @tracked instruction: Instruction | null = null;
  @tracked previewContainer: HTMLElement | null = null;
  @tracked isMoveDialogOpen = false;
  cancelExpandFn: (() => void) | null = null;
  actionMenuTrigger: HTMLElement | null = null;

  constructor(owner: Owner, args: TreeItem['args']) {
    super(owner, args);
    registerDestructor(this, () => this.cancelExpand());

    monitorForElements(this, {
      canMonitor: ({ source }) => source.data['uniqueContextId'] === this.args.tree.uniqueContextId,
      onDragStart: this.updateIsParentOfInstruction,
      onDrag: this.updateIsParentOfInstruction,
      onDrop: () => {
        this.clearParentOfInstructionState();
      },
    });
  }

  clearParentOfInstructionState = () => {
    if (this.state === 'parent-of-instruction') this.state = 'idle';
  };

  // When an item has an instruction applied
  // we are highlighting it's parent item for improved clarity
  shouldHighlightParent = (location: DragLocationHistory): boolean => {
    const target = location.current.dropTargets[0];

    if (!target) {
      return false;
    }

    const instruction = extractInstruction(target.data);

    if (!instruction) {
      return false;
    }

    const targetId = target.data['id'];
    if (typeof targetId !== 'string') return false;

    const path = this.args.tree.getPathToItem(targetId);
    const parentLevel: number = getParentLevelOfInstruction(instruction);
    const parentId = path[parentLevel];
    return parentId === this.item.id;
  };

  updateIsParentOfInstruction = ({ location }: { location: DragLocationHistory }) => {
    if (this.shouldHighlightParent(location)) {
      if (this.state !== 'parent-of-instruction') this.state = 'parent-of-instruction';
      return;
    }
    this.clearParentOfInstructionState();
  };

  get childModes(): ItemMode[] {
    return this.item.children.map(getItemMode);
  }

  get item() {
    return this.args.item;
  }

  get isOpenWithChildren() {
    return hasChildren(this.item) && this.item.isOpen;
  }

  get ariaControls() {
    return hasChildren(this.item) ? `tree-item-${this.item.id}--subtree` : undefined;
  }

  get ariaExpanded() {
    return hasChildren(this.item) ? String(Boolean(this.item.isOpen)) : undefined;
  }

  toggleOpen = () => {
    this.args.tree.dispatch({ type: 'toggle', itemId: this.item.id });
  };

  register = modifier((element: HTMLElement) =>
    this.args.tree.registerTreeItem({
      itemId: this.item.id,
      element,
      actionMenuTrigger: () => this.actionMenuTrigger,
    }),
  );

  setActionMenuTrigger = modifier((element: HTMLElement) => {
    this.actionMenuTrigger = element;
  });

  cancelExpand = () => {
    this.cancelExpandFn?.();
    this.cancelExpandFn = null;
  };

  // Draggable

  getInitialData = () => ({
    id: this.item.id,
    type: 'tree-item',
    isOpenOnDragStart: this.item.isOpen,
    uniqueContextId: this.args.tree.uniqueContextId,
  });

  onGenerateDragPreview = ({ nativeSetDragImage }: { nativeSetDragImage: DataTransfer['setDragImage'] | null }) => {
    setCustomNativeDragPreview({
      getOffset: pointerOutsideOfPreview({ x: '16px', y: '8px' }),
      render: ({ container }) => {
        this.previewContainer = container;
        return () => {
          this.previewContainer = null;
        };
      },
      nativeSetDragImage,
    });
  };

  onDragStart = ({ source }: { source: ElementDragPayload }) => {
    this.state = 'dragging';
    // collapse open items during a drag
    if (source.data['isOpenOnDragStart']) {
      this.args.tree.dispatch({ type: 'collapse', itemId: this.item.id });
    }
  };

  onDrop = ({ source }: { source: ElementDragPayload }) => {
    this.state = 'idle';
    if (source.data['isOpenOnDragStart']) {
      this.args.tree.dispatch({ type: 'expand', itemId: this.item.id });
    }
  };

  // Drop target

  getData = ({ input, element }: { input: Input; element: Element }) => {
    const item = this.item;
    const data = { id: item.id };

    return attachInstruction(data, {
      input,
      element,
      indentPerLevel,
      currentLevel: this.args.level,
      mode: this.args.mode,
      block: item.isDraft ? ['make-child'] : [],
    });
  };

  canDrop = ({ source }: { source: ElementDragPayload }) =>
    source.data['type'] === 'tree-item' && source.data['uniqueContextId'] === this.args.tree.uniqueContextId;

  getIsSticky = () => true;

  setInstruction(instruction: Instruction | null) {
    if (!isSameInstruction(this.instruction, instruction)) this.instruction = instruction;
  }

  onChange = ({ self, source }: ElementDropTargetEventBasePayload) => {
    const item = this.item;
    const instruction = extractInstruction(self.data);

    if (source.data['id'] !== item.id) {
      // expand after 500ms if still merging
      if (instruction?.type === 'make-child' && item.children.length && !item.isOpen && !this.cancelExpandFn) {
        this.cancelExpandFn = delay({
          waitMs: 500,
          fn: () => this.args.tree.dispatch({ type: 'expand', itemId: item.id }),
        });
      }
      if (instruction?.type !== 'make-child' && this.cancelExpandFn) {
        this.cancelExpand();
      }

      this.setInstruction(instruction);
      return;
    }
    if (instruction?.type === 'reparent') {
      this.setInstruction(instruction);
      return;
    }
    this.setInstruction(null);
  };

  clearInstruction = () => {
    this.cancelExpand();
    this.instruction = null;
  };

  // Move dialog

  openMoveDialog = () => {
    this.isMoveDialogOpen = true;
  };

  closeMoveDialog = () => {
    this.isMoveDialogOpen = false;
    // As ADS's modal: return focus to where it was before the dialog (the menu's trigger).
    schedule('afterRender', () => {
      if (document.activeElement === document.body || !document.activeElement) this.actionMenuTrigger?.focus();
    });
  };

  <template>
    <div class="tree-item {{if (isIdle this.state) 'is-idle'}}">
      <button
        aria-expanded={{this.ariaExpanded}}
        aria-controls={{this.ariaControls}}
        class="tree-item__button"
        id="tree-item-{{this.item.id}}"
        type="button"
        data-index={{@index}}
        data-level={{@level}}
        data-testid="tree-item-{{this.item.id}}"
        style={{indentStyle @level}}
        {{on "click" this.toggleOpen}}
        {{this.register}}
        {{draggable
          getInitialData=this.getInitialData
          onGenerateDragPreview=this.onGenerateDragPreview
          onDragStart=this.onDragStart
          onDrop=this.onDrop
        }}
        {{dropTargetForElements
          getData=this.getData
          canDrop=this.canDrop
          getIsSticky=this.getIsSticky
          onDragEnter=this.onChange
          onDrag=this.onChange
          onDragLeave=this.clearInstruction
          onDrop=this.clearInstruction
        }}
      >
        <span
          class="tree-item__inner tree-legacy-item__inner
            {{if (isDragging this.state) 'is-dragging'}}
            {{if (isParentOfInstruction this.state) 'is-parent-of-instruction'}}"
        >
          <ItemIcon @item={{this.item}} />
          <span class="tree-item__label">Item {{this.item.id}}</span>
          <small class="tree-item__id">
            {{~#if this.item.isDraft}}<code>Draft</code>{{/if~}}
            <code class="tree-legacy-item__debug">({{@mode}})</code>
          </small>
        </span>
        {{#if this.instruction}}
          <DropIndicator @instruction={{this.instruction}} />
        {{/if}}
      </button>
      <DropdownMenu as |dd|>
        <Button
          @appearance="subtle"
          @spacing="compact"
          class="tree-item__action"
          {{this.setActionMenuTrigger}}
          {{dd.trigger}}
        >
          <:before><Icon @name="show-more-horizontal" @label="Actions" @color="var(--ds-icon-subtle)" @size="small" /></:before>
        </Button>
        <dd.Menu>
          <DropdownItemGroup>
            <dd.Item @onClick={{this.openMoveDialog}}>Move</dd.Item>
          </DropdownItemGroup>
        </dd.Menu>
      </DropdownMenu>
    </div>
    {{#if this.isOpenWithChildren}}
      <div id={{this.ariaControls}}>
        {{#each this.item.children key="id" as |child index|}}
          <TreeItem
            @item={{child}}
            @level={{inc @level}}
            @mode={{get this.childModes index}}
            @index={{index}}
            @tree={{@tree}}
          />
        {{/each}}
      </div>
    {{/if}}
    {{#if this.isMoveDialogOpen}}
      <MoveDialog @onClose={{this.closeMoveDialog}} @itemId={{this.item.id}} @tree={{@tree}} />
    {{/if}}
    {{#if this.previewContainer}}
      {{#in-element this.previewContainer insertBefore=null}}
        <div class="tree-item-preview tree-legacy-item-preview">Item {{this.item.id}}</div>
      {{/in-element}}
    {{/if}}
  </template>
}

const isIdle = (state: string) => state === 'idle';
const isDragging = (state: string) => state === 'dragging';
const isParentOfInstruction = (state: string) => state === 'parent-of-instruction';
const inc = (n: number) => n + 1;

/* ------------------------------------------------------------------------------------------------
 * Tree (`tree-legacy.tsx`)
 * ---------------------------------------------------------------------------------------------- */

export default class TreeLegacyExample extends Component {
  @tracked state: TreeState = getInitialTreeState();
  treeItemRegistry = createTreeItemRegistry();
  uniqueContextId = Symbol('unique-id');

  constructor(owner: Owner, args: object) {
    super(owner, args);

    monitorForElements(this, {
      canMonitor: ({ source }) => source.data['uniqueContextId'] === this.uniqueContextId,
      onDrop: (args) => {
        const { location, source } = args;
        // didn't drop on anything
        if (!location.current.dropTargets.length) {
          return;
        }

        if (source.data['type'] === 'tree-item') {
          const itemId = source.data['id'] as string;

          const target = location.current.dropTargets[0]!;
          const targetId = target.data['id'] as string;

          const instruction: Instruction | null = extractInstruction(target.data);

          if (instruction !== null) {
            this.dispatch({ type: 'instruction', instruction, itemId, targetId });
          }
        }
      },
    });

    registerDestructor(this, () => liveRegion.cleanup());
  }

  get data() {
    return this.state.data;
  }

  dispatch = (action: TreeAction) => {
    this.state = treeStateReducer(this.state, action);
    const { lastAction } = this.state;
    if (lastAction) schedule('afterRender', () => this.afterAction(lastAction));
  };

  afterAction(lastAction: TreeAction) {
    const { registry } = this.treeItemRegistry;
    // focus is more reliable after a timeout
    setTimeout(() => {
      if (lastAction.type === 'modal-move') {
        const parentName = lastAction.targetId === '' ? 'the root' : `Item ${lastAction.targetId}`;

        liveRegion.announce(`You've moved Item ${lastAction.itemId} to position ${lastAction.index + 1} in ${parentName}.`);

        const entry = registry.get(lastAction.itemId);
        if (entry) {
          triggerPostMoveFlash(entry.element);
        }

        /**
         * Only moves triggered by the modal will result in focus being
         * returned to the trigger.
         */
        entry?.actionMenuTrigger()?.focus();

        return;
      }

      if (lastAction.type === 'instruction') {
        const entry = registry.get(lastAction.itemId);
        if (entry) {
          triggerPostMoveFlash(entry.element);
        }

        return;
      }
    });
  }

  /**
   * Returns the items that the item with `itemId` can be moved to.
   *
   * Uses a depth-first search (DFS) to compile a list of possible targets.
   */
  getMoveTargets = ({ itemId }: { itemId: string }) => {
    const data = this.data;

    const targets = [];

    const searchStack = Array.from(data);
    while (searchStack.length > 0) {
      const node = searchStack.pop();

      if (!node) {
        continue;
      }

      /**
       * If the current node is the item we want to move, then it is not a valid
       * move target and neither are its children.
       */
      if (node.id === itemId) {
        continue;
      }

      /**
       * Draft items cannot have children.
       */
      if (node.isDraft) {
        continue;
      }

      targets.push(node);

      node.children.forEach((childNode) => searchStack.push(childNode));
    }

    return targets;
  };

  getChildrenOfItem = (itemId: string) => {
    const data = this.data;

    /**
     * An empty string is representing the root
     */
    if (itemId === '') {
      return data;
    }

    const item = tree.find(data, itemId);
    if (!item) throw new Error(`Invariant failed: no item ${itemId}`);
    return item.children;
  };

  context: TreeContextValue = {
    dispatch: this.dispatch,
    uniqueContextId: this.uniqueContextId,
    getPathToItem: (targetId: string) => tree.getPathToItem({ current: this.data, targetId }) ?? [],
    getMoveTargets: this.getMoveTargets,
    getChildrenOfItem: this.getChildrenOfItem,
    registerTreeItem: this.treeItemRegistry.registerTreeItem,
  };

  get modes(): ItemMode[] {
    return this.data.map(getItemMode);
  }

  <template>
    <div class="tree-example">
      <div class="tree" id="tree">
        {{#each this.data key="id" as |item index|}}
          <TreeItem @item={{item}} @level={{0}} @mode={{get this.modes index}} @index={{index}} @tree={{this.context}} />
        {{/each}}
      </div>
    </div>
  </template>
}
