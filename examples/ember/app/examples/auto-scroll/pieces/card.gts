/** Port of `auto-scroll/examples/pieces/card.tsx`. */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { htmlSafe } from '@ember/template';
import type { TOC } from '@ember/component/template-only';
import { modifier } from 'ember-modifier';
import { draggable, dropTargetForElements } from 'ember-pragmatic-dnd';
import type { ElementDragPayload } from 'ember-pragmatic-dnd';
import { preserveOffsetOnSource } from '@atlaskit/pragmatic-drag-and-drop/utils/preserve-offset-on-source';
import { setCustomNativeDragPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/set-custom-native-drag-preview';
import type { DragLocationHistory } from '@atlaskit/pragmatic-drag-and-drop/types';

export type TItem = { id: string };

type CardState =
  | { type: 'idle' }
  | { type: 'preview'; container: HTMLElement; rect: DOMRect }
  | { type: 'is-dragging' }
  | { type: 'is-over' };

const idle: CardState = { type: 'idle' };
const isDragging: CardState = { type: 'is-dragging' };
const isOver: CardState = { type: 'is-over' };

const sizeStyle = (rect: DOMRect) => htmlSafe(`width: ${rect.width}px; height: ${rect.height}px`);

const CardPreview: TOC<{ Args: { rect: DOMRect } }> =
  <template>
    <div class="as-card" style={{sizeStyle @rect}}></div>
  </template>;

export default class Card extends Component<{ Args: { item: TItem } }> {
  @tracked state: CardState = idle;
  element: HTMLElement | null = null;

  ref = modifier((element: HTMLElement) => {
    this.element = element;
  });

  get stateClass() {
    return this.state.type === 'is-dragging' || this.state.type === 'is-over' ? this.state.type : '';
  }

  get preview() {
    return this.state.type === 'preview' ? this.state : null;
  }

  onGenerateDragPreview = ({
    source,
    nativeSetDragImage,
    location,
  }: {
    source: ElementDragPayload;
    nativeSetDragImage: DataTransfer['setDragImage'] | null;
    location: DragLocationHistory;
  }) => {
    // Using a custom native drag preview so that we get a nicer border radius on the preview
    setCustomNativeDragPreview({
      nativeSetDragImage,
      getOffset: preserveOffsetOnSource({ element: source.element, input: location.initial.input }),
      render: ({ container }) => {
        this.state = { type: 'preview', container, rect: source.element.getBoundingClientRect() };
        return () => {
          this.state = isDragging;
        };
      },
    });
  };

  setDragging = () => {
    this.state = isDragging;
  };
  setIdle = () => {
    this.state = idle;
  };
  setOver = () => {
    this.state = isOver;
  };
  getIsSticky = () => true;
  canDrop = ({ source }: { source: ElementDragPayload }) => source.element !== this.element;

  <template>
    <div
      class="as-card {{this.stateClass}}"
      data-testid={{@item.id}}
      {{this.ref}}
      {{draggable
        onGenerateDragPreview=this.onGenerateDragPreview
        onDragStart=this.setDragging
        onDrop=this.setIdle
      }}
      {{dropTargetForElements
        getIsSticky=this.getIsSticky
        canDrop=this.canDrop
        onDragStart=this.setOver
        onDragEnter=this.setOver
        onDragLeave=this.setIdle
        onDrop=this.setIdle
      }}
    ></div>
    {{#if this.preview}}
      {{#in-element this.preview.container insertBefore=null}}
        <CardPreview @rect={{this.preview.rect}} />
      {{/in-element}}
    {{/if}}
  </template>
}
