/**
 * Port of `core/examples/post-drop-bug-fix-simple.tsx`: cards that count their `mouseenter`,
 * `mouseleave`, `dragstart` and `drop` events, swapped on drop. Used to check the "honey pot" fix:
 * after a drop the browser must not fire `mouseenter`/`mouseleave` on the wrong elements.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import type Owner from '@ember/owner';
import { draggable, dropTargetForElements, monitorForElements } from 'ember-pragmatic-dnd';
import './post-drop-bug-fix-simple.css';

export const meta = {
  title: 'Post drop bug fix (simple)',
  upstream: 'core/examples/post-drop-bug-fix-simple.tsx',
};

const eq = (a: unknown, b: unknown) => a === b;

type Counts = {
  dragstart: number;
  drop: number;
  click: number;
  mouseenter: number;
  mouseleave: number;
};

class Card extends Component<{ Args: { cardId: string } }> {
  @tracked counts: Counts = { dragstart: 0, drop: 0, click: 0, mouseenter: 0, mouseleave: 0 };
  @tracked state: 'idle' | 'is-over' = 'idle';

  increment(key: keyof Counts) {
    this.counts = { ...this.counts, [key]: this.counts[key] + 1 };
  }

  getInitialData = () => ({ cardId: this.args.cardId });
  getData = () => ({ cardId: this.args.cardId });
  onDragStartDraggable = () => this.increment('dragstart');
  setOver = () => {
    this.state = 'is-over';
  };
  setIdle = () => {
    this.state = 'idle';
  };
  onDrop = () => {
    this.increment('drop');
    this.state = 'idle';
  };
  onMouseEnter = () => this.increment('mouseenter');
  onMouseLeave = () => this.increment('mouseleave');
  onClick = () => this.increment('click');

  <template>
    {{! template-lint-disable no-invalid-interactive }}
    <div
      class="pdbf-card pdbf-interactive {{if (eq this.state 'is-over') 'is-over'}}"
      data-testid={{@cardId}}
      {{draggable getInitialData=this.getInitialData onDragStart=this.onDragStartDraggable}}
      {{dropTargetForElements
        getData=this.getData
        onDragStart=this.setOver
        onDragEnter=this.setOver
        onDragLeave=this.setIdle
        onDrop=this.onDrop
      }}
      {{on "mouseenter" this.onMouseEnter}}
      {{on "mouseleave" this.onMouseLeave}}
      {{on "click" this.onClick}}
    >
      {{@cardId}}
      <small>
        mouseenter:{{this.counts.mouseenter}}
        mouseleave:{{this.counts.mouseleave}}
        dragstart:{{this.counts.dragstart}}
        drop:{{this.counts.drop}}
      </small>
    </div>
  </template>
}

type CardData = { id: string };

function getCards(): CardData[] {
  return Array.from({ length: 30 }, (_, index) => ({ id: `card-${index}` }));
}

export default class DropTest extends Component {
  @tracked cards: CardData[] = getCards();
  @tracked dragCount = 0;

  constructor(owner: Owner, args: object) {
    super(owner, args);
    monitorForElements(this, {
      onDrop: (args) => {
        const destination = args.location.current.dropTargets[0];
        if (!destination) return;
        const cards = this.cards;
        const startIndex = cards.findIndex((card) => card.id === args.source.data['cardId']);
        const finishIndex = cards.findIndex((card) => card.id === destination.data['cardId']);

        // swapping
        const newList = [...cards];
        newList[startIndex] = cards[finishIndex]!;
        newList[finishIndex] = cards[startIndex]!;

        this.cards = newList;
        this.dragCount = this.dragCount + 1;
      },
    });
  }

  <template>
    <div class="pdbf-stack">
      <h4 class="pdbf-title">Swap items on drop</h4>
      <h5 class="pdbf-title" data-testid="drag-count">Drags completed: {{this.dragCount}}</h5>
      {{! template-lint-disable no-noninteractive-tabindex }}
      <div
        class="pdbf-list pdbf-interactive"
        tabindex="0"
        data-testid="scroll-container"
        role="region"
        aria-label="Scrollable content"
      >
        {{#each this.cards key="id" as |card|}}
          <Card @cardId={{card.id}} />
        {{/each}}
      </div>
    </div>
  </template>
}
