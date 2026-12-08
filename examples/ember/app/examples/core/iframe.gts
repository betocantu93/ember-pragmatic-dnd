/**
 * Port of `core/examples/iframe.tsx`: a draggable that attaches native (external) text data and a
 * drop target for external text, rendered in the page and again in a child iframe that loads this
 * same example. Dragging works between the parent window and the iframe in both directions.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { draggable } from 'ember-pragmatic-dnd';
import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external';
import { containsText } from '@atlaskit/pragmatic-drag-and-drop/utils/contains-text';
import { getText } from '@atlaskit/pragmatic-drag-and-drop/utils/get-text';
import type { ExternalDragType } from '@atlaskit/pragmatic-drag-and-drop/types';
import './iframe.css';

export const meta = { title: 'iframe', upstream: 'core/examples/iframe.tsx' };

export default class IframeOuter extends Component {
  @tracked dragCount = 0;
  @tracked latestDropData = 'none';
  isInIframe = typeof window === 'undefined' ? false : window.parent !== window;
  src = window.location.href;

  get where() {
    return this.isInIframe ? 'iframe' : 'parent';
  }

  getInitialDataForExternal = () => {
    const data = this.isInIframe
      ? `Drag from iframe: ${this.dragCount}`
      : `Drag from parent: ${this.dragCount}`;
    return { 'text/plain': data };
  };

  onDraggableDrop = () => {
    this.dragCount = this.dragCount + 1;
  };

  onDragLeave = () => {};

  onDrop = ({ source }: { source: ExternalDragType['payload'] }) => {
    this.latestDropData = getText({ source }) ?? '';
  };

  <template>
    <div class="iframe-app {{if this.isInIframe 'is-in-iframe'}}">
      <h3>{{if this.isInIframe "Child iframe" "Parent window"}}</h3>
      <div
        class="iframe-draggable"
        draggable="true"
        data-testid="draggable-in-{{this.where}}"
        {{draggable
          getInitialDataForExternal=this.getInitialDataForExternal
          onDrop=this.onDraggableDrop
        }}
      >
        Drag me (I attach native data)
      </div>
      <div
        class="iframe-drop-target"
        data-testid="drop-target-in-{{this.where}}"
        {{dropTargetForExternal
          canDrop=containsText
          onDragLeave=this.onDragLeave
          onDrop=this.onDrop
        }}
      >
        <h4>Drop target</h4>
        <div>Latest drop data: {{this.latestDropData}}</div>
      </div>
      {{#unless this.isInIframe}}
        <iframe
          title="child iframe"
          class="iframe-child"
          src={{this.src}}
          data-testid="child-iframe"
        ></iframe>
      {{/unless}}
    </div>
  </template>
}
