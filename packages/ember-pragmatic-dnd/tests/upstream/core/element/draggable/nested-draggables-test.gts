// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/draggable/nested-draggables.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { draggable } from '#src/index.ts';
import { byTest, setupPdnd, userEvent } from '../../../../helpers/pdnd.ts';

module('upstream | element/draggable/nested-draggables', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('should allow nested draggables', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);

    await render(
      <template>
        <div
          data-test="parent"
          {{draggable
            onDragStart=(push "parent:start")
            onDrop=(push "parent:drop")
          }}
        >
          <div
            data-test="child"
            {{draggable
              onDragStart=(push "child:start")
              onDrop=(push "child:drop")
            }}
          ></div>
        </div>
      </template>,
    );

    // lets drag the child
    userEvent.lift(byTest('child'));
    userEvent.drop(document.body);

    assert.deepEqual(ordered, ['child:start', 'child:drop']);
    ordered.length = 0;

    // now lets drag the parent
    userEvent.lift(byTest('parent'));
    userEvent.drop(document.body);
    assert.deepEqual(ordered, ['parent:start', 'parent:drop']);
  });
});
