/**
 * 1,000 cards (10 columns × 100), every card draggable and a drop target with closest-edge
 * detection, every column a drop target with auto-scroll. Not an upstream example: it measures
 * what upstream sells itself on (no work per pointer move unless something changed), and the
 * cost of the Ember layer on top.
 *
 * `?mode=raw` builds the same board calling upstream's `draggable()`/`dropTargetForElements()`
 * directly from a function modifier (what an app without ember-pragmatic-dnd would write), so
 * tests/playwright/ember/perf/ can compare the two.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { modifier } from 'ember-modifier';
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
  DraggableState,
  DropTargetState,
} from 'ember-pragmatic-dnd';
import { autoScrollForElements } from 'ember-pragmatic-dnd/auto-scroll/element';
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
import {
  draggable as rawDraggable,
  dropTargetForElements as rawDropTarget,
} from '@atlaskit/pragmatic-drag-and-drop/adapter/element-adapter';
import { combine } from '@atlaskit/pragmatic-drag-and-drop/utils/combine';
import { attachClosestEdge, extractClosestEdge, type Edge } from '@atlaskit/pragmatic-drag-and-drop-hitbox/closest-edge';
import { getReorderDestinationIndex } from '@atlaskit/pragmatic-drag-and-drop-hitbox/util/get-reorder-destination-index';
import { reorder } from '@atlaskit/pragmatic-drag-and-drop/utils/reorder';
import './performance.css';

export const meta = { title: '1,000 cards', upstream: '(none: performance check)' };

type Card = { id: string; title: string };
type Column = { id: string; title: string; cards: Card[] };

const COLUMNS = 10;
const CARDS_PER_COLUMN = 100;

function initialColumns(): Column[] {
  return Array.from({ length: COLUMNS }, (_, c) => ({
    id: `col-${c}`,
    title: `Column ${c + 1}`,
    cards: Array.from({ length: CARDS_PER_COLUMN }, (_, i) => ({
      id: `card-${c}-${i}`,
      title: `Card ${c * CARDS_PER_COLUMN + i + 1}`,
    })),
  }));
}

const cardKey = Symbol('card');
type CardData = { [cardKey]: true; cardId: string; columnId: string };
const isCardData = (d: Record<string | symbol, unknown>): d is CardData => d[cardKey] === true;

class CardView extends Component<{ Args: { card: Card; columnId: string } }> {
  drag = new DraggableState();
  drop = new DropTargetState<CardData & { [k: symbol]: unknown }>();

  get data(): CardData {
    return { [cardKey]: true, cardId: this.args.card.id, columnId: this.args.columnId };
  }

  get closestEdge(): Edge | null {
    const { data, source } = this.drop;
    if (!data || !source || source.data['cardId'] === this.args.card.id) return null;
    return extractClosestEdge(data);
  }

  getInitialData = () => this.data;
  getData = ({ input, element }: { input: Parameters<typeof attachClosestEdge>[1]['input']; element: Element }) =>
    attachClosestEdge(this.data, { input, element, allowedEdges: ['top', 'bottom'] });
  canDrop = ({ source }: { source: { data: Record<string | symbol, unknown> } }) => isCardData(source.data);

  <template>
    <div
      class="perf-card {{if this.drag.isDragging 'is-dragging'}}"
      data-testid={{@card.id}}
      {{draggable getInitialData=this.getInitialData state=this.drag}}
      {{dropTargetForElements getData=this.getData canDrop=this.canDrop state=this.drop}}
    >{{@card.title}}
      {{#if this.closestEdge}}<DropIndicator @edge={{this.closestEdge}} @gap="8px" />{{/if}}
    </div>
  </template>
}

/** The same card, wired by hand with upstream's functions (mode=raw). */
class RawCardView extends Component<{ Args: { card: Card; columnId: string } }> {
  @tracked closestEdge: Edge | null = null;
  @tracked isDragging = false;

  wire = modifier((element: HTMLElement, [card, columnId]: [Card, string]) => {
    const data: CardData = { [cardKey]: true, cardId: card.id, columnId };
    const setEdge = (edge: Edge | null) => {
      if (this.closestEdge !== edge) this.closestEdge = edge;
    };
    return combine(
      rawDraggable({
        element,
        getInitialData: () => data,
        onDragStart: () => (this.isDragging = true),
        onDrop: () => (this.isDragging = false),
      }),
      rawDropTarget({
        element,
        canDrop: ({ source }) => isCardData(source.data),
        getData: ({ input }) => attachClosestEdge(data, { input, element, allowedEdges: ['top', 'bottom'] }),
        onDragEnter: ({ self, source }) => setEdge(source.element === element ? null : extractClosestEdge(self.data)),
        onDrag: ({ self, source }) => setEdge(source.element === element ? null : extractClosestEdge(self.data)),
        onDragLeave: () => setEdge(null),
        onDrop: () => setEdge(null),
      }),
    );
  });

  <template>
    <div
      class="perf-card {{if this.isDragging 'is-dragging'}}"
      data-testid={{@card.id}}
      {{this.wire @card @columnId}}
    >{{@card.title}}
      {{#if this.closestEdge}}<DropIndicator @edge={{this.closestEdge}} @gap="8px" />{{/if}}
    </div>
  </template>
}

class ColumnView extends Component<{ Args: { column: Column; raw: boolean } }> {
  drop = new DropTargetState();
  getData = () => ({ columnId: this.args.column.id });

  <template>
    <section class="perf-column {{if this.drop.isInnermost 'is-over'}}" data-testid={{@column.id}}>
      <h3>{{@column.title}} <small>{{@column.cards.length}}</small></h3>
      <div
        class="perf-column__cards"
        {{dropTargetForElements getData=this.getData state=this.drop}}
        {{autoScrollForElements}}
      >
        {{#each @column.cards key="id" as |card|}}
          {{#if @raw}}
            <RawCardView @card={{card}} @columnId={{@column.id}} />
          {{else}}
            <CardView @card={{card}} @columnId={{@column.id}} />
          {{/if}}
        {{/each}}
      </div>
    </section>
  </template>
}

export default class PerformanceBoard extends Component {
  @tracked columns = initialColumns();
  raw = typeof location !== 'undefined' && new URLSearchParams(location.search).get('mode') === 'raw';
  monitor = monitorForElements(this, {
    canMonitor: ({ source }) => isCardData(source.data),
    onDrop: ({ source, location }) => {
      const target = location.current.dropTargets[0];
      if (!target || !isCardData(source.data)) return;
      this.move(source.data, target.data);
    },
  });

  move(source: CardData, targetData: Record<string | symbol, unknown>) {
    const from = this.columns.find((c) => c.id === source.columnId);
    if (!from) return;
    const startIndex = from.cards.findIndex((c) => c.id === source.cardId);
    const card = from.cards[startIndex]!;
    if (isCardData(targetData)) {
      const to = this.columns.find((c) => c.id === targetData.columnId)!;
      const indexOfTarget = to.cards.findIndex((c) => c.id === targetData.cardId);
      const edge = extractClosestEdge(targetData);
      if (to === from) {
        const finishIndex = getReorderDestinationIndex({ startIndex, indexOfTarget, closestEdgeOfTarget: edge, axis: 'vertical' });
        this.replace(from, { ...from, cards: reorder({ list: from.cards, startIndex, finishIndex }) });
      } else {
        const insertAt = edge === 'bottom' ? indexOfTarget + 1 : indexOfTarget;
        const toCards = [...to.cards];
        toCards.splice(insertAt, 0, card);
        this.columns = this.columns.map((c) =>
          c === from ? { ...from, cards: from.cards.filter((x) => x !== card) } : c === to ? { ...to, cards: toCards } : c,
        );
      }
    } else if (typeof targetData['columnId'] === 'string') {
      const to = this.columns.find((c) => c.id === targetData['columnId'])!;
      if (to === from) return;
      this.columns = this.columns.map((c) =>
        c === from ? { ...from, cards: from.cards.filter((x) => x !== card) } : c === to ? { ...to, cards: [...to.cards, card] } : c,
      );
    }
  }

  replace(old: Column, next: Column) {
    this.columns = this.columns.map((c) => (c === old ? next : c));
  }

  <template>
    <div class="perf-board" data-mode={{if this.raw "raw" "ember"}}>
      {{#each this.columns key="id" as |column|}}
        <ColumnView @column={{column}} @raw={{this.raw}} />
      {{/each}}
    </div>
  </template>
}
