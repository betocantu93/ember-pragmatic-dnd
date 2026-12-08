// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/external/drop-targets/nested.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { dropTargetForExternal } from '#src/adapter/drop-target-for-external.ts';
import { monitorForExternal } from '#src/adapter/monitor-for-external.ts';
import {
  byTest,
  fireEvent,
  nativeDrag,
  setupPdnd,
  testOwner,
} from '../../../../helpers/pdnd.ts';

module('upstream | external/drop-targets/nested', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('nested drop targets should be supported', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);

    monitorForExternal(testOwner(), {
      onDragStart: () => ordered.push('monitor:start'),
      onDropTargetChange: () => ordered.push('monitor:change'),
      onDrag: () => ordered.push('monitor:drag'),
    });
    await render(
      <template>
        <div
          data-test="A"
          {{dropTargetForExternal
            onDropTargetChange=(push "a:change")
            onDragEnter=(push "a:enter")
            onDragLeave=(push "a:leave")
            onDrag=(push "a:drag")
          }}
        >
          <div
            data-test="B"
            {{dropTargetForExternal
              onDropTargetChange=(push "b:change")
              onDragEnter=(push "b:enter")
              onDragLeave=(push "b:leave")
              onDrag=(push "b:drag")
            }}
          ></div>
        </div>
      </template>,
    );

    nativeDrag.startExternal({
      items: [{ type: 'text/plain', data: 'Hello world' }],
    });

    assert.deepEqual(ordered, ['monitor:start']);
    ordered.length = 0;

    fireEvent.dragOver(byTest('B'));

    assert.deepEqual(ordered, [
      'b:change',
      'b:enter',
      'a:change',
      'a:enter',
      'monitor:change',
    ]);
    ordered.length = 0;

    fireEvent.dragOver(byTest('A'));

    assert.deepEqual(ordered, [
      'b:change',
      'b:leave',
      'a:change',
      'monitor:change',
    ]);
  });
});
