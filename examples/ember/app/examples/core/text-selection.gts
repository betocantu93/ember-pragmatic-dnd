/**
 * Port of `core/examples/text-selection.tsx`: select some text and drag it onto the drop target
 * (text selection adapter), which shows the latest dropped text.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import type Owner from '@ember/owner';
import { modifier } from 'ember-modifier';
import { dropTargetForTextSelection } from 'ember-pragmatic-dnd/adapter/drop-target-for-text-selection';
import { monitorForTextSelection } from 'ember-pragmatic-dnd/adapter/monitor-for-text-selection';
import type { TextSelectionDragType } from '@atlaskit/pragmatic-drag-and-drop/types';
import './text-selection.css';

export const meta = { title: 'Text selection', upstream: 'core/examples/text-selection.tsx' };

type DropTargetStatus = 'idle' | 'potential' | 'over';

class DropTarget extends Component {
  @tracked state: DropTargetStatus = 'idle';
  @tracked latestText = '(none)';
  element: Element | null = null;

  constructor(owner: Owner, args: object) {
    super(owner, args);
    monitorForTextSelection(this, {
      onDragStart: ({ location }) => {
        if (location.current.dropTargets[0]?.element === this.element) {
          this.state = 'over';
        } else {
          this.state = 'potential';
        }
      },
      onDrop: () => {
        this.state = 'idle';
      },
    });
  }

  ref = modifier((element: Element) => {
    this.element = element;
  });

  onDragEnter = () => {
    this.state = 'over';
  };
  onDragLeave = () => {
    this.state = 'potential';
  };
  onDrop = ({ source }: { source: TextSelectionDragType['payload'] }) => {
    this.latestText = source.plain;
  };

  get stateClass() {
    return this.state === 'idle' ? '' : `is-${this.state}`;
  }

  <template>
    <div
      class="ts-container ts-drop-target {{this.stateClass}}"
      data-testid="drop-target"
      {{this.ref}}
      {{dropTargetForTextSelection
        onDragEnter=this.onDragEnter
        onDragLeave=this.onDragLeave
        onDrop=this.onDrop
      }}
    >
      <div class="ts-stack">
        <strong>Drop select text on me</strong>
        <div>
          Latest dropped text: <code>"{{this.latestText}}"</code>
        </div>
      </div>
    </div>
  </template>
}

<template>
  <div class="ts-layout">
    <div class="ts-container">
      <span data-testid="text">
        Here is some text <em>for you</em> to select <strong>and drag</strong>
      </span>
    </div>
    <DropTarget />
  </div>
</template>
