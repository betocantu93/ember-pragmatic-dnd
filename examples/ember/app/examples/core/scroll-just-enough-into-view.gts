/**
 * Port of `core/examples/scroll-just-enough-into-view.tsx`: cards in a scroll container that is
 * too small for them. When a partly hidden card is dragged, `scrollJustEnoughIntoView` scrolls it
 * into full view (so the drag preview is complete), and does not scroll a fully visible card.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import type { TOC } from '@ember/component/template-only';
import { draggable, dropTargetForElements } from 'ember-pragmatic-dnd';
import { scrollJustEnoughIntoView } from '@atlaskit/pragmatic-drag-and-drop/utils/scroll-just-enough-into-view';
import type { ElementDragPayload } from 'ember-pragmatic-dnd';
import './global-styles.css';
import './scroll-just-enough-into-view.css';

export const meta = {
  title: 'Scroll just enough into view',
  upstream: 'core/examples/scroll-just-enough-into-view.tsx',
};

const cardCount = 3;

class Draggable extends Component<{ Args: { testId: string } }> {
  @tracked state: 'idle' | 'dragging' = 'idle';

  onGenerateDragPreview = ({ source }: { source: ElementDragPayload }) => {
    scrollJustEnoughIntoView({ element: source.element });
    this.state = 'dragging';
  };

  onDrop = () => {
    this.state = 'idle';
  };

  <template>
    <div
      class="sjeiv-card"
      data-testid={{@testId}}
      data-state={{this.state}}
      {{draggable onGenerateDragPreview=this.onGenerateDragPreview onDrop=this.onDrop}}
    >
      {{@testId}}
    </div>
  </template>
}

/** Port of `core/examples/_util/scrollable-drop-target.tsx`. */
const ScrollableDropTarget: TOC<{ Args: { testId: string }; Blocks: { default: [] } }> = <template>
  {{! `tabindex="0"` + `role="region"` + `aria-label` make the scrollable region keyboard-reachable and labelled (axe `scrollable-region-focusable`). }}
  {{! template-lint-disable no-noninteractive-tabindex }}
  <div
    class="sjeiv-container"
    data-testid={{@testId}}
    tabindex="0"
    role="region"
    aria-label="Cards"
    {{dropTargetForElements}}
  >
    {{yield}}
  </div>
</template>;

const cards = Array.from({ length: cardCount }, (_, index) => `card-${index}`);

<template>
  <ScrollableDropTarget @testId="container">
    {{#each cards as |testId|}}
      <Draggable @testId={{testId}} />
    {{/each}}
  </ScrollableDropTarget>
</template>
