/**
 * Port of `core/examples/stickiness.tsx`: list items and their list are "sticky" drop targets
 * (`getIsSticky: () => true`), so when the drag leaves every drop target (e.g. onto the element
 * beside the list), they stay the current drop targets.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { draggable, dropTargetForElements } from 'ember-pragmatic-dnd';
import './stickiness.css';

export const meta = { title: 'Stickiness', upstream: 'core/examples/stickiness.tsx' };

type ItemData = { id: string; label: string };

const defaultItems: ItemData[] = [
  { id: 'task-1', label: 'Organize a team-building event' },
  { id: 'task-2', label: 'Create and maintain office inventory' },
  { id: 'task-3', label: 'Update company website content' },
  { id: 'task-4', label: 'Plan and execute marketing campaigns' },
  { id: 'task-5', label: 'Coordinate employee training sessions' },
  { id: 'task-6', label: 'Manage facility maintenance' },
  { id: 'task-7', label: 'Organize customer feedback surveys' },
  { id: 'task-8', label: 'Coordinate travel arrangements' },
];

/** Shared by the list items and the list: a sticky drop target that tracks "dragged over". */
class StickyTarget<S = object> extends Component<S> {
  @tracked isBeingDraggedOver = false;
  getIsSticky = () => true;
  setOver = () => {
    this.isBeingDraggedOver = true;
  };
  setNotOver = () => {
    this.isBeingDraggedOver = false;
  };
}

class ListItem extends StickyTarget<{ Args: { itemData: ItemData; index: number } }> {
  <template>
    <div
      class="stickiness-item {{if this.isBeingDraggedOver 'is-dragged-over'}}"
      data-testid="list-item-{{@index}}"
      {{draggable}}
      {{dropTargetForElements
        getIsSticky=this.getIsSticky
        onDragEnter=this.setOver
        onDragStart=this.setOver
        onDragLeave=this.setNotOver
        onDrop=this.setNotOver
      }}
    >
      <div
        data-testid="list-item-{{@index}}.drag-indicator"
        data-is-dragged-over="{{this.isBeingDraggedOver}}"
      ></div>
      <div class="stickiness-item__label">{{@itemData.label}}</div>
    </div>
  </template>
}

export default class StickinessExample extends StickyTarget {
  items = defaultItems;

  <template>
    <div class="stickiness-inline">
      <div data-testid="list-container" data-is-dragged-over="{{this.isBeingDraggedOver}}">
        <div
          class="stickiness-container {{if this.isBeingDraggedOver 'is-dragged-over'}}"
          {{dropTargetForElements
            getIsSticky=this.getIsSticky
            onDragEnter=this.setOver
            onDragStart=this.setOver
            onDragLeave=this.setNotOver
            onDrop=this.setNotOver
          }}
        >
          {{#each this.items as |itemData index|}}
            <ListItem @itemData={{itemData}} @index={{index}} />
          {{/each}}
        </div>
      </div>
      <div data-testid="element-without-drop-target">Element without drop target</div>
    </div>
  </template>
}
