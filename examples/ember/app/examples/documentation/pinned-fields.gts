/**
 * Port of the pinned fields example (`documentation/examples/pieces/pinned-fields/*`), in its
 * "current guidelines" experience (`pieces/pinned-fields/experience/current-guidelines.tsx`, shown
 * by `documentation/examples/list-comparison.tsx`): a list of issue fields, reordered by dragging
 * a whole field. A field fades while it is dragged, and a drop indicator shows where it will land
 * (hidden where dropping would not move it).
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import type Owner from '@ember/owner';
import type { TOC } from '@ember/component/template-only';
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
  type ElementDragPayload,
  type ElementDropTargetEventBasePayload,
} from 'ember-pragmatic-dnd';
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
import type { Edge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge';
import { attachClosestEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge/attach-closest-edge';
import { extractClosestEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge/extract-closest-edge';
import { reorderWithEdge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/util/reorder-with-edge';
import { preventUnhandled } from '@atlaskit/pragmatic-drag-and-drop/utils/prevent-unhandled';
import { getPersonFromPosition } from '#app/lib/data/people/index.ts';
import { Avatar, Badge } from '#app/lib/ui/misc.gts';
import './pinned-fields.css';

export const meta = {
  title: 'Pinned fields',
  upstream: 'documentation/examples/pieces/pinned-fields/experience/current-guidelines.tsx',
};

/* -------------------------------------------------------------------------------------------------
 * pieces/pinned-fields/data.tsx
 * ---------------------------------------------------------------------------------------------- */

// Upstream's avatars are remote images of Kirby and Yoshi; the port uses local avatars.
const kirby = getPersonFromPosition({ position: 20 }).avatarUrl;
const yoshi = getPersonFromPosition({ position: 32 }).avatarUrl;

type DataItem =
  | { id: 'priority'; label: string }
  | { id: 'assignee' | 'reporter'; label: string; name: string; avatar: string }
  | { id: 'labels'; label: string; tags: string[] }
  | { id: 'story-points'; label: string; points: number }
  | { id: 'due-date'; label: string; value: number };

const initialData: DataItem[] = [
  { id: 'priority', label: 'Priority' },
  { id: 'assignee', label: 'Assignee', name: 'Kirby', avatar: kirby },
  { id: 'reporter', label: 'Reporter', name: 'Yoshi', avatar: yoshi },
  { id: 'labels', label: 'Labels', tags: ['jira', 'work-item-view'] },
  { id: 'story-points', label: 'Story point estimate', points: 3 },
  { id: 'due-date', label: 'Due date', value: 0 },
];

/** `@atlaskit/date`'s default format (`MMM DD, YYYY`), in local time. */
function formatDate(value: unknown): string {
  const date = new Date(Number(value));
  const month = date.toLocaleString('en-US', { month: 'short' });
  return `${month} ${String(date.getDate()).padStart(2, '0')}, ${date.getFullYear()}`;
}

const MajorPriorityIcon: TOC<object> = <template>
  <svg width="24" height="24" viewBox="0 0 24 24" fill="none" aria-hidden="true">
    <path
      d="M12.5215 14.1467L12.6247 14.2191L17.6247 18.2191C18.056 18.5641 18.1259 19.1934 17.7809 19.6247C17.4624 20.0228 16.9017 20.113 16.4781 19.8531L16.3753 19.7809L12 16.28L7.62469 19.7809C7.22661 20.0993 6.65978 20.0643 6.30357 19.7178L6.21913 19.6247C5.90066 19.2266 5.93574 18.6598 6.28222 18.3036L6.3753 18.2191L11.3753 14.2191C11.7073 13.9535 12.1664 13.9294 12.5215 14.1467Z"
      fill="#FF8F73"
    />
    <path
      d="M12.5215 9.14669L12.6247 9.21913L17.6247 13.2191C18.056 13.5641 18.1259 14.1934 17.7809 14.6247C17.4624 15.0228 16.9017 15.113 16.4781 14.8531L16.3753 14.7809L12 11.28L7.6247 14.7809C7.22661 15.0993 6.65979 15.0643 6.30358 14.7178L6.21914 14.6247C5.90067 14.2266 5.93575 13.6598 6.28223 13.3036L6.37531 13.2191L11.3753 9.21913C11.7073 8.95352 12.1664 8.92937 12.5215 9.14669Z"
      fill="#FF7452"
    />
    <path
      d="M12.5215 4.14669L12.6247 4.21913L17.6247 8.21913C18.056 8.56414 18.1259 9.19343 17.7809 9.62469C17.4624 10.0228 16.9017 10.113 16.4781 9.85315L16.3753 9.78087L12 6.28L7.6247 9.78087C7.22661 10.0993 6.65979 10.0643 6.30358 9.71778L6.21914 9.62469C5.90067 9.22661 5.93575 8.65978 6.28223 8.30358L6.37531 8.21913L11.3753 4.21913C11.7073 3.95352 12.1664 3.92937 12.5215 4.14669Z"
      fill="#FF5630"
    />
  </svg>
</template>;

const is = (item: DataItem, id: DataItem['id']) => item.id === id;
const prop = <K extends string>(item: DataItem, key: K): unknown => (item as Record<string, unknown>)[key];
const str = (value: unknown) => String(value);
const list = (value: unknown) => (Array.isArray(value) ? (value as string[]) : []);

/** The content of each field (upstream: `initialData[].content`). */
const FieldContent: TOC<{ Args: { item: DataItem } }> = <template>
  {{#if (is @item "priority")}}
    <div class="pf-content-with-icon">
      <div class="pf-content-with-icon__icon"><MajorPriorityIcon /></div>
      <div>Major</div>
    </div>
  {{else if (is @item "labels")}}
    {{! @atlaskit/tag-group, @atlaskit/tag (not removable) }}
    <div class="pf-tag-group">
      {{#each (list (prop @item "tags")) as |tag|}}
        <span class="pf-tag">{{tag}}</span>
      {{/each}}
    </div>
  {{else if (is @item "story-points")}}
    <Badge>{{str (prop @item "points")}}</Badge>
  {{else if (is @item "due-date")}}
    {{! @atlaskit/date }}
    <time class="pf-date">{{formatDate (prop @item "value")}}</time>
  {{else}}
    <div class="pf-content-with-icon">
      <div class="pf-content-with-icon__icon"><Avatar @size="small" @src={{str (prop @item "avatar")}} /></div>
      <div>{{str (prop @item "name")}}</div>
    </div>
  {{/if}}
</template>;

/* -------------------------------------------------------------------------------------------------
 * pieces/pinned-fields/hooks/use-sortable-field.tsx + experience/current-guidelines.tsx
 * ---------------------------------------------------------------------------------------------- */

const type = 'current-guidelines';

function shouldHideDropIndicator({
  closestEdge,
  sourceIndex,
  targetIndex,
}: {
  closestEdge: Edge | null;
  sourceIndex: number;
  targetIndex: number;
}) {
  const isTargetingSelf = sourceIndex === targetIndex;
  const isTargetingBottomOfPrevious = closestEdge === 'bottom' && targetIndex === sourceIndex - 1;
  const isTargetingTopOfNext = closestEdge === 'top' && targetIndex === sourceIndex + 1;
  return isTargetingSelf || isTargetingBottomOfPrevious || isTargetingTopOfNext;
}

class DraggableField extends Component<{ Args: { item: DataItem; index: number } }> {
  @tracked isDragging = false;
  @tracked closestEdge: Edge | null = null;

  get data() {
    return { id: this.args.item.id, index: this.args.index, type };
  }

  getInitialData = () => this.data;

  onDragStart = () => {
    this.isDragging = true;
  };

  onDragEnd = () => {
    this.isDragging = false;
  };

  getIsSticky = () => true;

  canDrop = ({ source }: { source: ElementDragPayload }) => source.data['type'] === type;

  getData = ({ input, element }: { input: Parameters<typeof attachClosestEdge>[1]['input']; element: Element }) =>
    attachClosestEdge(this.data, { element, input, allowedEdges: ['top', 'bottom'] });

  onDrag = ({ self, source }: ElementDropTargetEventBasePayload) => {
    const closestEdge = extractClosestEdge(self.data);
    const sourceIndex = source.data['index'];
    if (typeof sourceIndex !== 'number') return;
    const next = shouldHideDropIndicator({ closestEdge, sourceIndex, targetIndex: this.args.index })
      ? null
      : closestEdge;
    if (this.closestEdge !== next) this.closestEdge = next;
  };

  clearEdge = () => {
    this.closestEdge = null;
  };

  <template>
    <div
      class="pf-field pf-field--draggable {{if this.isDragging 'pf-disabled'}}"
      data-testid="pf-field-{{@item.id}}"
      {{draggable getInitialData=this.getInitialData onDragStart=this.onDragStart onDrop=this.onDragEnd}}
      {{dropTargetForElements
        getIsSticky=this.getIsSticky
        canDrop=this.canDrop
        getData=this.getData
        onDrag=this.onDrag
        onDragLeave=this.clearEdge
        onDrop=this.clearEdge
      }}
    >
      <div class="pf-field__label {{if this.isDragging 'pf-disabled'}}">{{@item.label}}</div>
      <div>
        <FieldContent @item={{@item}} />
        {{#if this.closestEdge}}
          <DropIndicator @edge={{this.closestEdge}} @gap="8px" />
        {{/if}}
      </div>
    </div>
  </template>
}

/* -------------------------------------------------------------------------------------------------
 * pieces/hooks/use-top-level-wiring.tsx + pieces/pinned-fields/index.tsx
 * ---------------------------------------------------------------------------------------------- */

export default class PinnedFieldsWithCurrentGuidelines extends Component {
  @tracked data: DataItem[] = initialData;

  constructor(owner: Owner, args: object) {
    super(owner, args);
    // Initializes the data, monitors drops to reorder the data, and cancels unhandled drops
    monitorForElements(this, {
      onDragStart: ({ source }) => {
        if (source.data['type'] !== type) return;
        preventUnhandled.start();
      },
      onDrop: ({ location, source }) => {
        if (source.data['type'] !== type) return;
        preventUnhandled.stop();
        const destination = location.current.dropTargets[0];
        if (!destination) return;
        if (destination.data['type'] !== source.data['type']) return;
        const startIndex = source.data['index'];
        const indexOfTarget = destination.data['index'];
        if (typeof startIndex !== 'number' || typeof indexOfTarget !== 'number') return;
        this.data = reorderWithEdge({
          list: this.data,
          closestEdgeOfTarget: extractClosestEdge(destination.data),
          startIndex,
          indexOfTarget,
          axis: 'vertical',
        });
      },
    });
  }

  <template>
    <div class="pf-container">
      <div class="pf-header">Pinned fields</div>
      <div class="pf-list">
        {{#each this.data key="id" as |item index|}}
          <DraggableField @item={{item}} @index={{index}} />
        {{/each}}
      </div>
    </div>
  </template>
}
