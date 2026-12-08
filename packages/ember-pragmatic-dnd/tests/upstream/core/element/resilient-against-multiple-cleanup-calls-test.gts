// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/resilient-against-multiple-cleanup-calls.spec.ts
//
// Ember: there is no cleanup function to call twice; a registration's cleanup is the modifier's
// teardown, which Ember runs once. These tests remove the modifier (a conditional modifier on an
// element that stays), then do the Ember equivalent of the second cleanup call (removing the
// element / re-rendering the conditional), and check the other registrations are unaffected.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { draggable, dropTargetForElements } from '#src/index.ts';
import { byTest, setupPdnd, userEvent } from '../../../helpers/pdnd.ts';

class Registrations {
  @tracked a = true;
  @tracked renderA = true;
  @tracked first = true;
  @tracked second = false;
  @tracked revision = 1;
}

const and = (a: unknown, b: unknown) => Boolean(a) && Boolean(b);

module(
  'upstream | element/resilient-against-multiple-cleanup-calls',
  function (hooks) {
    setupRenderingTest(hooks);
    setupPdnd(hooks);

    test('calling cleanup multiple times for a draggable should not affect other draggables', async function (assert) {
      const ordered: string[] = [];
      const push = (value: string) => () => ordered.push(value);
      const r = new Registrations();

      await render(
        <template>
          {{#if r.renderA}}
            <div
              data-test="A"
              {{(if r.a (modifier draggable onDragStart=(push "a:start")))}}
            ></div>
          {{/if}}
          <div data-test="B" {{draggable onDragStart=(push "b:start")}}></div>
        </template>,
      );
      const A = byTest('A');
      const B = byTest('B');

      userEvent.lift(A);
      userEvent.drop(A);

      assert.deepEqual(ordered, ['a:start']);
      ordered.length = 0;

      // Ember: `cleanupA()` is removing A's `{{draggable}}`
      r.a = false;
      await settled();

      userEvent.lift(A);
      userEvent.drop(A);

      // No longer listening to drag events for A
      assert.deepEqual(ordered, []);

      // Call cleanup function for A again
      // Ember: removing A's element as well (its draggable is already torn down)
      r.renderA = false;
      await settled();

      userEvent.lift(B);
      userEvent.drop(B);

      // Should still be listening to drag events for B
      assert.deepEqual(ordered, ['b:start']);
    });

    test('calling cleanup multiple times for a drop target registration should not affect other registrations for that element', async function (assert) {
      const r = new Registrations();

      await render(
        <template>
          <div
            data-test="dropTarget"
            {{(if (and r.first r.revision) (modifier dropTargetForElements))}}
            {{(if r.second (modifier dropTargetForElements))}}
          ></div>
        </template>,
      );
      const dropTarget = byTest('dropTarget');

      assert.dom(dropTarget).hasAttribute('data-drop-target-for-element');

      // Ember: `cleanup1()` is removing the first `{{dropTargetForElements}}`
      r.first = false;
      await settled();

      assert
        .dom(dropTarget)
        .doesNotHaveAttribute('data-drop-target-for-element');

      // Create a separate drop target registration for the same element
      r.second = true;
      await settled();

      assert.dom(dropTarget).hasAttribute('data-drop-target-for-element');

      // Call the cleanup function for the first drop target registration of the element
      // Ember: re-rendering the first registration's (still false) condition
      r.revision = 2;
      await settled();

      // The drop target registration should still be active
      assert.dom(dropTarget).hasAttribute('data-drop-target-for-element');

      // Ember: `cleanup2()` is removing the second `{{dropTargetForElements}}`
      r.second = false;
      await settled();

      assert
        .dom(dropTarget)
        .doesNotHaveAttribute('data-drop-target-for-element');
    });
  },
);
