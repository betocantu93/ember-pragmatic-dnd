// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/monitor/adding-monitors-during-events.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { draggable, monitorForElements } from '#src/index.ts';
import {
  byTest,
  fireEvent,
  raf,
  setupPdnd,
  testOwner,
} from '../../../../helpers/pdnd.ts';

module(
  'upstream | element/monitor/adding-monitors-during-events',
  function (hooks) {
    setupRenderingTest(hooks);
    setupPdnd(hooks);

    test('should not call a new monitor for an active event', async function (assert) {
      const ordered: string[] = [];

      await render(
        <template>
          <div data-test="A" {{draggable}}></div>
        </template>,
      );
      const A = byTest('A');
      monitorForElements(testOwner(), {
        onGenerateDragPreview: () => {
          ordered.push('first:preview');
          monitorForElements(testOwner(), {
            onGenerateDragPreview: () => {
              ordered.push('second:preview');
            },
            // the monitor will be called for the next event
            onDragStart: () => {
              ordered.push('second:start');
            },
          });
        },
        onDragStart: () => ordered.push('first:start'),
      });

      fireEvent.dragStart(A);

      assert.deepEqual(ordered, ['first:preview']);
      ordered.length = 0;

      raf.step();

      assert.deepEqual(ordered, ['first:start', 'second:start']);
      ordered.length = 0;

      // finishing the first drag
      fireEvent.dragEnd(window);

      // starting another drag
      fireEvent.dragStart(A);

      // on the next drag, the new monitor has it's `onGenerateDragPreview` function called
      assert.deepEqual(ordered, ['first:preview', 'second:preview']);
    });
  },
);
