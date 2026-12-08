// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/draggable/start-location.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { draggable, dropTargetForElements } from '#src/index.ts';
import { byTest, setupPdnd, userEvent } from '../../../../helpers/pdnd.ts';

module('upstream | element/draggable/start-location', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('scenario: [] (lifting outside a drop target)', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);

    await render(
      <template>
        <div
          data-test="draggable"
          {{draggable onDragStart=(push "draggable:start")}}
        ></div>
      </template>,
    );

    userEvent.lift(byTest('draggable'));

    assert.deepEqual(ordered, ['draggable:start']);
  });

  test('scenario: [B, A] (lifting inside drop targets)', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);

    await render(
      <template>
        <div {{dropTargetForElements onDragStart=(push "a:start")}}>
          <div {{dropTargetForElements onDragStart=(push "b:start")}}>
            <div
              data-test="draggable"
              {{draggable onDragStart=(push "draggable:start")}}
            ></div>
          </div>
        </div>
      </template>,
    );

    userEvent.lift(byTest('draggable'));

    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
  });
});
