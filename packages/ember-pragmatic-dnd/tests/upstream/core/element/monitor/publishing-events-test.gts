// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/monitor/publishing-events.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { destroy } from '@ember/destroyable';
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
} from '#src/index.ts';
import type { ElementMonitorGetFeedbackArgs } from '#src/index.ts';
import {
  byTest,
  calledTimes,
  calledWith,
  fireEvent,
  getDefaultInput,
  raf,
  setupPdnd,
  spy,
  testOwner,
  userEvent,
} from '../../../../helpers/pdnd.ts';

module('upstream | element/monitor/publishing-events', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('should publish events on active monitors during a drag', async function (assert) {
    const ordered: string[] = [];

    await render(
      <template>
        <div data-test="draggable" {{draggable}}></div>
      </template>,
    );
    monitorForElements(testOwner(), {
      canMonitor: () => true,
      onGenerateDragPreview: () => ordered.push('monitor1'),
    });
    monitorForElements(testOwner(), {
      canMonitor: () => false,
      onGenerateDragPreview: () => ordered.push('monitor2'),
    });

    fireEvent.dragStart(byTest('draggable'));

    assert.deepEqual(ordered, ['monitor1']);
  });

  test('should allow monitors to be added during a drag', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    await render(
      <template>
        <div
          data-test="A"
          {{draggable
            onGenerateDragPreview=(push "a:preview")
            onDragStart=(push "a:start")
            onDrag=(push "a:drag")
            onDropTargetChange=(push "a:change")
            onDrop=(push "a:drop")
          }}
          {{dropTargetForElements}}
        ></div>
      </template>,
    );
    const A = byTest('A');

    // lifting in [A]
    userEvent.lift(A);
    assert.deepEqual(ordered, ['a:preview', 'a:start']);
    ordered.length = 0;

    // now adding monitor
    monitorForElements(testOwner(), {
      onGenerateDragPreview: () => ordered.push('monitor:preview'),
      onDragStart: () => ordered.push('monitor:start'),
      onDrag: () => ordered.push('monitor:drag'),
      onDropTargetChange: () => ordered.push('monitor:change'),
      onDrop: () => ordered.push('monitor:drop'),
    });

    // [A] -> []
    fireEvent.dragEnter(document.body);
    assert.deepEqual(ordered, ['a:change', 'monitor:change']);
    ordered.length = 0;

    // dragging over []
    fireEvent.dragOver(document.body);
    raf.step();
    assert.deepEqual(ordered, ['a:drag', 'monitor:drag']);
    ordered.length = 0;

    // cancel
    fireEvent.dragEnd(document.body);
    assert.deepEqual(ordered, ['a:drop', 'monitor:drop']);
    ordered.length = 0;
  });

  test('should allow monitors to be removed during a drag', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);

    await render(
      <template>
        <div
          data-test="A"
          {{draggable
            onGenerateDragPreview=(push "a:preview")
            onDragStart=(push "a:start")
            onDrag=(push "a:drag")
            onDropTargetChange=(push "a:change")
            onDrop=(push "a:drop")
          }}
          {{dropTargetForElements}}
        ></div>
      </template>,
    );
    const A = byTest('A');
    const monitorOwner = testOwner();
    monitorForElements(monitorOwner, {
      onGenerateDragPreview: () => ordered.push('monitor:preview'),
      onDragStart: () => ordered.push('monitor:start'),
      onDrag: () => ordered.push('monitor:drag'),
      onDropTargetChange: () => ordered.push('monitor:change'),
      onDrop: () => ordered.push('monitor:drop'),
    });

    // lifting in [A]
    userEvent.lift(A);
    assert.deepEqual(ordered, [
      'a:preview',
      'monitor:preview',
      'a:start',
      'monitor:start',
    ]);
    ordered.length = 0;

    // now removing monitor
    // no more events published to the monitor
    // Ember: `cleanupMonitor()` is destroying the monitor's owner
    destroy(monitorOwner);

    // [A] -> []
    fireEvent.dragEnter(document.body);
    assert.deepEqual(ordered, ['a:change']);
    ordered.length = 0;

    // dragging over []
    fireEvent.dragOver(document.body);
    raf.step();
    assert.deepEqual(ordered, ['a:drag']);
    ordered.length = 0;

    // cancel
    fireEvent.dragEnd(document.body);
    assert.deepEqual(ordered, ['a:drop']);
    ordered.length = 0;
  });

  test('should only call canMonitor() at the start of a drag for mounted monitors', async function (assert) {
    const ordered: string[] = [];
    const canMonitor = spy(() => true);

    await render(
      <template>
        <div data-test="A" {{draggable}} {{dropTargetForElements}}></div>
      </template>,
    );
    const A = byTest('A');
    monitorForElements(testOwner(), {
      canMonitor: canMonitor,
      onGenerateDragPreview: () => ordered.push('monitor:preview'),
      onDragStart: () => ordered.push('monitor:start'),
      onDrag: () => ordered.push('monitor:drag'),
      onDropTargetChange: () => ordered.push('monitor:change'),
      onDrop: () => ordered.push('monitor:drop'),
    });

    // doing a few drag operations to see that `canMonitor` is only called once per operation
    for (let i = 0; i < 5; i++) {
      // lifting in [A]
      calledTimes(assert, canMonitor, 0);
      fireEvent.dragStart(A);
      calledTimes(assert, canMonitor, 1);
      canMonitor.reset();
      assert.deepEqual(ordered, ['monitor:preview']);
      ordered.length = 0;

      // finish lift
      raf.step();
      assert.deepEqual(ordered, ['monitor:start']);
      ordered.length = 0;

      // [A] -> []
      fireEvent.dragEnter(document.body);
      assert.deepEqual(ordered, ['monitor:change']);
      ordered.length = 0;

      // dragging over []
      fireEvent.dragOver(document.body);
      raf.step();
      assert.deepEqual(ordered, ['monitor:drag']);
      ordered.length = 0;

      // cancel
      fireEvent.dragEnd(document.body);
      assert.deepEqual(ordered, ['monitor:drop']);
      ordered.length = 0;

      calledTimes(assert, canMonitor, 0);
    }
  });

  test('should allow canMonitor() to return different results between drags', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    let canMonitor: boolean = false;

    await render(
      <template>
        <div
          data-test="A"
          {{draggable
            onGenerateDragPreview=(push "draggable:preview")
            onDrop=(push "draggable:drop")
          }}
          {{dropTargetForElements}}
        ></div>
      </template>,
    );
    const A = byTest('A');
    monitorForElements(testOwner(), {
      canMonitor: () => canMonitor,
      onGenerateDragPreview: () => ordered.push('monitor:preview'),
      onDrop: () => ordered.push('monitor:drop'),
    });

    // drag1: lifting in [A]
    fireEvent.dragStart(A);
    assert.deepEqual(ordered, ['draggable:preview']);
    ordered.length = 0;

    // finishing drag1
    fireEvent.dragEnd(window);
    assert.deepEqual(ordered, ['draggable:drop']);
    ordered.length = 0;

    // drag2: lifting in [A] again, but allowing monitoring this time
    canMonitor = true;
    fireEvent.dragStart(A);
    assert.deepEqual(ordered, ['draggable:preview', 'monitor:preview']);
    ordered.length = 0;

    // finishing drag1
    fireEvent.dragEnd(window);
    assert.deepEqual(ordered, ['draggable:drop', 'monitor:drop']);
  });

  test('should not publish events to a monitor if it is added during an active event and removed before the next event', async function (assert) {
    const ordered: string[] = [];
    let cleanupMonitor: () => void = () => {};
    const onDragStart = () => {
      ordered.push('draggable:start');
    };
    const onDrop = () => ordered.push('draggable:drop');

    await render(
      <template>
        <div
          data-test="A"
          {{draggable onDragStart=onDragStart onDrop=onDrop}}
          {{dropTargetForElements}}
        ></div>
      </template>,
    );
    monitorForElements(testOwner(), {
      onDragStart: () => {
        ordered.push('monitor(a):start');
        const owner = testOwner();
        monitorForElements(owner, {
          // won't be called for this event
          onDragStart: () => ordered.push('monitor(b):start'),
          onDrop: () => ordered.push('monitor(b):drop'),
        });
        cleanupMonitor = () => destroy(owner);
      },
      onDrop: () => ordered.push('monitor(a):drop'),
    });

    // lifting in [A] which will add a monitor during the event
    userEvent.lift(byTest('A'));
    assert.deepEqual(ordered, ['draggable:start', 'monitor(a):start']);
    ordered.length = 0;

    // now removing monitor before the next event
    cleanupMonitor();

    // cancel
    fireEvent.dragEnd(document.body);
    assert.deepEqual(ordered, ['draggable:drop', 'monitor(a):drop']);
    ordered.length = 0;
  });

  test('should call canMonitor() when a monitor is registered, if it is registered during a drag', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    const canMonitor = spy(() => true);
    const getInitialData = () => ({ name: 'Alex' });
    const getData = () => ({ name: 'Sam' });

    await render(
      <template>
        <div
          data-test="A"
          {{draggable
            getInitialData=getInitialData
            onGenerateDragPreview=(push "a:preview")
            onDragStart=(push "a:start")
            onDrag=(push "a:drag")
            onDropTargetChange=(push "a:change")
            onDrop=(push "a:drop")
          }}
          {{dropTargetForElements getData=getData}}
        ></div>
      </template>,
    );
    const A = byTest('A');

    // lifting in [A]
    const initialInput = getDefaultInput({ clientX: 20 });
    userEvent.lift(A, initialInput);
    assert.deepEqual(ordered, ['a:preview', 'a:start']);
    ordered.length = 0;

    // new monitor not called yet (it has not been registered yet)
    assert.false(canMonitor.called);

    // now adding monitor
    monitorForElements(testOwner(), {
      canMonitor: canMonitor,
      onGenerateDragPreview: () => ordered.push('monitor:preview'),
      onDragStart: () => ordered.push('monitor:start'),
      onDrag: () => ordered.push('monitor:drag'),
      onDropTargetChange: () => ordered.push('monitor:change'),
      onDrop: () => ordered.push('monitor:drop'),
    });
    {
      calledTimes(assert, canMonitor, 1);
      const expected: ElementMonitorGetFeedbackArgs = {
        source: {
          element: A,
          data: { name: 'Alex' },
          dragHandle: null,
        },
        initial: {
          input: initialInput,
          dropTargets: [
            {
              element: A,
              dropEffect: 'move',
              data: { name: 'Sam' },
              isActiveDueToStickiness: false,
            },
          ],
        },
      };
      calledWith(assert, canMonitor, expected);
      canMonitor.reset();
    }

    // [A] -> []
    const dragEnterInput = getDefaultInput({ clientX: 10 });
    fireEvent.dragEnter(document.body, dragEnterInput);
    assert.deepEqual(ordered, ['a:change', 'monitor:change']);
    ordered.length = 0;

    // dragging over []
    fireEvent.dragOver(document.body);
    raf.step();
    assert.deepEqual(ordered, ['a:drag', 'monitor:drag']);
    ordered.length = 0;

    // cancel
    fireEvent.dragEnd(document.body);
    assert.deepEqual(ordered, ['a:drop', 'monitor:drop']);
    ordered.length = 0;
    calledTimes(assert, canMonitor, 0);

    // starting another drag
    fireEvent.dragStart(A);

    // on the next drag, the new monitor has it's `onGenerateDragPreview` function called
    assert.deepEqual(ordered, ['a:preview', 'monitor:preview']);
  });

  test('should not publish events to monitors added during a drag if they say they cannot monitor events', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    const canMonitor = spy(() => false);

    await render(
      <template>
        <div
          data-test="A"
          {{draggable
            onGenerateDragPreview=(push "a:preview")
            onDragStart=(push "a:start")
            onDrag=(push "a:drag")
            onDropTargetChange=(push "a:change")
            onDrop=(push "a:drop")
          }}
          {{dropTargetForElements}}
        ></div>
      </template>,
    );

    // lifting in [A]
    userEvent.lift(byTest('A'));
    assert.deepEqual(ordered, ['a:preview', 'a:start']);
    ordered.length = 0;

    // now adding monitor
    monitorForElements(testOwner(), {
      canMonitor: canMonitor,
      onGenerateDragPreview: () => ordered.push('monitor:preview'),
      onDragStart: () => ordered.push('monitor:start'),
      onDrag: () => ordered.push('monitor:drag'),
      onDropTargetChange: () => ordered.push('monitor:change'),
      onDrop: () => ordered.push('monitor:drop'),
    });

    // [A] -> []
    fireEvent.dragEnter(document.body);
    // checking if monitor can be used (but it will say false)
    calledTimes(assert, canMonitor, 1);
    canMonitor.reset();
    assert.deepEqual(ordered, ['a:change']);
    ordered.length = 0;

    // dragging over []
    fireEvent.dragOver(document.body);
    raf.step();
    assert.deepEqual(ordered, ['a:drag']);
    ordered.length = 0;

    // cancel
    fireEvent.dragEnd(document.body);
    assert.deepEqual(ordered, ['a:drop']);
    ordered.length = 0;
    calledTimes(assert, canMonitor, 0);
  });
});
