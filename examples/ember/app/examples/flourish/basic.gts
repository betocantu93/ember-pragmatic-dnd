/**
 * Port of `flourish/examples/basic.tsx`: `triggerPostMoveFlash()` on a card, run from a button.
 */
import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { modifier } from 'ember-modifier';
import { triggerPostMoveFlash } from '@atlaskit/pragmatic-drag-and-drop-flourish/trigger-post-move-flash';
import { Button } from '#app/lib/ui/button.gts';
import './basic.css';

export const meta = { title: 'Post move flash', upstream: 'flourish/examples/basic.tsx' };

export default class BasicExample extends Component {
  card: HTMLElement | null = null;

  setCard = modifier((element: HTMLElement) => {
    this.card = element;
    return () => {
      this.card = null;
    };
  });

  runAnimation = () => {
    const element = this.card;
    if (!element) return;
    triggerPostMoveFlash(element);
  };

  <template>
    <div class="flourish-basic">
      <div class="flourish-basic__card" data-testid="flash-card" {{this.setCard}}></div>
      <Button {{on "click" this.runAnimation}}>Run animation</Button>
    </div>
  </template>
}
