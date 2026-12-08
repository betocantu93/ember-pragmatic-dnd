// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/monitor/removing-monitors-during-events.spec.ts
//
// Ember: upstream's `cleanupMonitor = combine(() => ordered.push('monitor:cleanup'), monitor)`
// is an owner with a destructor that logs, then a monitor registered for it; `cleanupMonitor()`
// is `destroy(owner)`. Ember runs destructors in the run loop, so the log is checked after
// `settled()`; the monitor itself must stop receiving events as soon as `destroy()` is called.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { destroy, registerDestructor } from '@ember/destroyable';
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
} from '#src/index.ts';
import {
  byTest,
  setupPdnd,
  testOwner,
  userEvent,
} from '../../../../helpers/pdnd.ts';

function monitorWithCleanupLog(
  ordered: string[],
  name: string,
  onDragStart: () => void,
): object {
  const owner = testOwner();
  registerDestructor(owner, () => ordered.push(`${name}:cleanup`));
  monitorForElements(owner, { onDragStart });
  return owner;
}

module(
  'upstream | element/monitor/removing-monitors-during-events',
  function (hooks) {
    setupRenderingTest(hooks);
    setupPdnd(hooks);

    test('should not call a monitor that is removed during an event (draggable removing monitor)', async function (assert) {
      const ordered: string[] = [];
      const onDragStart = () => {
        ordered.push('draggable:start');
        destroy(cleanupMonitor);
      };
      await render(
        <template>
          <div data-test="A" {{draggable onDragStart=onDragStart}}></div>
        </template>,
      );
      const cleanupMonitor = monitorWithCleanupLog(ordered, 'monitor', () =>
        ordered.push('monitor:start'),
      );

      userEvent.lift(byTest('A'));
      await settled();

      assert.deepEqual(ordered, ['draggable:start', 'monitor:cleanup']);
      ordered.length = 0;
    });

    test('should not call a monitor that is removed during an event (drop target removing monitor)', async function (assert) {
      const ordered: string[] = [];
      const onDragStart = () => {
        ordered.push('draggable:start');
      };
      const onDragStartA = () => {
        ordered.push('A:start');
        destroy(cleanupMonitor);
      };
      await render(
        <template>
          <div
            data-test="A"
            {{draggable onDragStart=onDragStart}}
            {{dropTargetForElements onDragStart=onDragStartA}}
          ></div>
        </template>,
      );
      const cleanupMonitor = monitorWithCleanupLog(ordered, 'monitor', () =>
        ordered.push('monitor:start'),
      );

      userEvent.lift(byTest('A'));
      await settled();

      assert.deepEqual(ordered, [
        'draggable:start',
        'A:start',
        'monitor:cleanup',
      ]);
      ordered.length = 0;
    });

    test('should not call a monitor that is removed during an event (monitor removing monitor)', async function (assert) {
      const ordered: string[] = [];

      monitorWithCleanupLog(ordered, 'monitor1', () => {
        ordered.push('monitor1:start');
        destroy(cleanupMonitor2);
      });
      const cleanupMonitor2 = monitorWithCleanupLog(ordered, 'monitor2', () =>
        ordered.push('monitor2:start'),
      );
      const onDragStart = () => {
        ordered.push('draggable:start');
      };
      await render(
        <template>
          <div data-test="A" {{draggable onDragStart=onDragStart}}></div>
        </template>,
      );

      userEvent.lift(byTest('A'));
      await settled();

      assert.deepEqual(ordered, [
        'draggable:start',
        'monitor1:start',
        'monitor2:cleanup',
      ]);
      ordered.length = 0;
    });
  },
);
