// Ember port of @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/react/adding-monitors-during-events.spec.tsx
//
// Upstream renders a React component whose layout effect (deps: `[isDragging]`) registers a
// monitor and a draggable; the monitor's `onGenerateDragPreview` sets `isDragging`, so a new render
// and a new effect (and so a new monitor) happen while the "dragstart" event is still being
// published. The new monitor must not be called for that event.
//
// Ember: `<App>` keeps `isDragging` as tracked state; the "effect" is an `<Effect>` component keyed
// on `isDragging` that registers `monitorForElements(this, ...)` in its constructor (and so a new
// monitor, the previous `<Effect>` and its monitor being destroyed, whenever `isDragging`
// changes); the draggable is `{{draggable}}` on a stable element (its args are read live, so no
// re-registration). "render" is logged by a helper in `<App>`'s template.
// - `setIsDragging(true)` is setting the tracked property: Ember re-renders in the run loop, after
//   the event, so the log is checked after `settled()`.
// - `flushSync(() => setIsDragging(true))` is setting it inside `run()`, which flushes the run
//   loop (render included) before returning, i.e. while the event is still being published.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { run } from '@ember/runloop';
import { array } from '@ember/helper';
import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import { tracked } from '@glimmer/tracking';
import { draggable, monitorForElements } from '#src/index.ts';
import { fireEvent, setupPdnd } from '../../../helpers/pdnd.ts';

type Add = (args: { label: string; isDragging: boolean }) => void;

interface EffectSignature {
  Args: {
    isDragging: boolean;
    add: Add;
    setIsDragging: (value: boolean) => void;
  };
}

class Effect extends Component<EffectSignature> {
  constructor(owner: Owner, args: EffectSignature['Args']) {
    super(owner, args);
    const { isDragging, add } = args;
    add({ label: 'effect', isDragging });

    monitorForElements(this, {
      onGenerateDragPreview: () => {
        add({ label: 'monitor+onGenerateDragPreview', isDragging });
        // setState will cause a render in the next microtask
        // https://twitter.com/alexandereardon/status/1585784101885263872

        // Because the microtask will fire after the iteration of all monitors
        // the new monitor would not be executed for the current event
        // So this test passed before the protection was added to only iterate
        // over active monitors
        this.args.setIsDragging(true);
      },
    });
  }
}

interface AppSignature {
  Args: { add: Add; flush: boolean };
}

class App extends Component<AppSignature> {
  @tracked isDragging = false;

  logRender = (isDragging: boolean): string => {
    this.args.add({ label: 'render', isDragging });
    return '';
  };

  setIsDragging = (value: boolean): void => {
    if (this.args.flush) {
      // the Ember counterpart of `flushSync()`: render before returning
      // eslint-disable-next-line ember/no-runloop
      run(() => {
        this.isDragging = value;
      });
    } else {
      this.isDragging = value;
    }
  };

  onGenerateDragPreview = (): void => {
    this.args.add({
      label: 'draggable+onGenerateDragPreview',
      isDragging: this.isDragging,
    });
  };

  <template>
    {{this.logRender this.isDragging}}
    {{#each (array this.isDragging) key="@identity" as |isDragging|}}
      <Effect
        @isDragging={{isDragging}}
        @add={{@add}}
        @setIsDragging={{this.setIsDragging}}
      />
    {{/each}}
    <div {{draggable onGenerateDragPreview=this.onGenerateDragPreview}}>Drag me</div>
  </template>
}

module('upstream | ember/adding-monitors-during-events', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('no double calls for created in effects', async function (assert) {
    const ordered: string[] = [];
    const add: Add = ({ label, isDragging }) => {
      ordered.push(`${label}:isDragging=${isDragging}`);
    };

    await render(<template><App @add={{add}} @flush={{false}} /></template>);

    // initial render
    assert.deepEqual(ordered, [
      'render:isDragging=false',
      'effect:isDragging=false',
    ]);
    ordered.length = 0;

    const draggableElement = document.querySelector('[draggable="true"]');
    if (!(draggableElement instanceof HTMLElement)) {
      throw new Error('unable to find draggable element');
    }

    fireEvent.dragStart(draggableElement);
    // Ember: the re-render happens in the run loop, after the event
    await settled();

    assert.deepEqual(ordered, [
      // event to trigger the state chance
      'draggable+onGenerateDragPreview:isDragging=false',
      'monitor+onGenerateDragPreview:isDragging=false',
      // a new render is run
      'render:isDragging=true',
      // a new effect is run an a new monitor is created
      'effect:isDragging=true',
      // `onDragStart` is _not_ called by the new monitor 💃
    ]);
  });

  test('no double calls for created in flushed effects', async function (assert) {
    const ordered: string[] = [];
    const add: Add = ({ label, isDragging }) => {
      ordered.push(`${label}:isDragging=${isDragging}`);
    };

    await render(<template><App @add={{add}} @flush={{true}} /></template>);

    // initial render
    assert.deepEqual(ordered, [
      'render:isDragging=false',
      'effect:isDragging=false',
    ]);
    ordered.length = 0;

    const draggableElement = document.querySelector('[draggable="true"]');
    if (!(draggableElement instanceof HTMLElement)) {
      throw new Error('unable to find draggable element');
    }

    // Ember: `run()` re-renders synchronously, during the event (like `flushSync`)
    fireEvent.dragStart(draggableElement);

    assert.deepEqual(ordered, [
      // event to trigger the state chance
      'draggable+onGenerateDragPreview:isDragging=false',
      'monitor+onGenerateDragPreview:isDragging=false',
      // a new render is run
      'render:isDragging=true',
      // a new effect is run an a new monitor is created
      'effect:isDragging=true',
      // `onDragStart` is _not_ called by the new monitor 💃
    ]);
  });
});
