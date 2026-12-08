/**
 * Port of `react-drop-indicator/examples/constellation/box/box-indent.tsx`: the line's `indent`,
 * animated across levels (unless the user prefers reduced motion).
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { registerDestructor } from '@ember/destroyable';
import type Owner from '@ember/owner';
import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box';
import './showcase.css';

export const meta = {
  title: 'Box: indent',
  upstream: 'react-drop-indicator/examples/constellation/box/box-indent.tsx',
};

const maxLevels = 6;
const indentPerLevel = 'var(--ds-space-500)';

export default class IndentExample extends Component {
  @tracked level = 0;

  constructor(owner: Owner, args: object) {
    super(owner, args);
    // A little animation to show off the line shifting between points
    // Not showing animation if the user prefers reduced motion
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    const timerId = window.setInterval(() => {
      this.level = (this.level + 1) % (maxLevels + 1);
    }, 1000);
    registerDestructor(this, () => window.clearInterval(timerId));
  }

  get indent(): string {
    return `calc(${this.level} * ${indentPerLevel})`;
  }

  <template>
    <div class="rdi-stack rdi-stack--050">
      <span class="rdi-text rdi-text--discovery">Full width element</span>
      <div class="rdi-indent-outer" data-level={{this.level}}>
        <DropIndicator @type="terminal" @edge="bottom" @indent={{this.indent}} />
      </div>
    </div>
  </template>
}
