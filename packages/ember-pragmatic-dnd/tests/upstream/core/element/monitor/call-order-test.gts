// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/monitor/call-order.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { destroy } from '@ember/destroyable';
import { draggable, monitorForElements } from '#src/index.ts';
import {
  byTest,
  fireEvent,
  setupPdnd,
  testOwner,
} from '../../../../helpers/pdnd.ts';

module('upstream | element/monitor/call-order', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('should call monitors in order in which they where bound', async function (assert) {
    const ordered: string[] = [];

    await render(
      <template>
        <div data-test="draggable" {{draggable}}></div>
      </template>,
    );
    monitorForElements(testOwner(), {
      onGenerateDragPreview: () => ordered.push('monitor1'),
    });
    monitorForElements(testOwner(), {
      onGenerateDragPreview: () => ordered.push('monitor2'),
    });

    fireEvent.dragStart(byTest('draggable'));

    assert.deepEqual(ordered, [
      // monitors ordered in bind order
      'monitor1',
      'monitor2',
    ]);
  });

  test('should monitors in latest bind order', async function (assert) {
    const ordered: string[] = [];
    await render(
      <template>
        <div data-test="draggable" {{draggable}}></div>
      </template>,
    );
    const owner1 = testOwner();
    monitorForElements(owner1, {
      onGenerateDragPreview: () => ordered.push('monitor1'),
    });
    monitorForElements(testOwner(), {
      onGenerateDragPreview: () => ordered.push('monitor2'),
    });

    // unbind first monitor
    // Ember: destroying the owner; its destructors (the upstream cleanup) run in the run loop.
    destroy(owner1);
    await settled();
    // add another monitor
    monitorForElements(testOwner(), {
      onGenerateDragPreview: () => ordered.push('monitor3'),
    });

    fireEvent.dragStart(byTest('draggable'));

    assert.deepEqual(ordered, [
      // monitors ordered in bind order
      'monitor2',
      'monitor3',
    ]);
  });
});
