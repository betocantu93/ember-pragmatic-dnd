// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/draggable/get-initial-data-for-external.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { draggable, dropTargetForElements } from '#src/index.ts';
import type { Input } from '@atlaskit/pragmatic-drag-and-drop/types';
import {
  byTest,
  calledTimes,
  fireEvent,
  getDefaultInput,
  raf,
  setupPdnd,
  spy,
  userEvent,
} from '../../../../helpers/pdnd.ts';

// `elementAdapterNativeDataKey` is not a public entry point of the package.
const elementAdapterNativeDataKey = 'application/vnd.pdnd';

module(
  'upstream | element/draggable/get-initial-data-for-external',
  function (hooks) {
    setupRenderingTest(hooks);
    // upstream: afterEach(() => fireEvent.dragEnd(window)), which `setupPdnd` also does
    setupPdnd(hooks);

    test('should be able to add data to the native store', async function (assert) {
      const ordered: string[] = [];
      const push = (value: string) => () => ordered.push(value);
      const getInitialData = () => ({ message: 'Own data' });
      const getInitialDataForExternal = () => ({
        'text/plain': 'External data',
      });

      await render(
        <template>
          <div
            data-test="A"
            {{draggable
              getInitialData=getInitialData
              getInitialDataForExternal=getInitialDataForExternal
              onDragStart=(push "draggable:start")
              onGenerateDragPreview=(push "draggable:preview")
            }}
            {{dropTargetForElements onDragStart=(push "target(element):start")}}
          ></div>
        </template>,
      );
      const A = byTest('A');

      // Ember: real browsers create no `dataTransfer` for a `new DragEvent()` without one (jsdom's
      // polyfill does), and upstream does not start a drag without it, so one is passed here.
      const start = new DragEvent('dragstart', {
        bubbles: true,
        cancelable: true,
        dataTransfer: new DataTransfer(),
      });
      A.dispatchEvent(start);

      // native data attached to event
      // Ember: compared without order. Upstream calls `setData()` for the external data first and
      // for its own key last; Chrome lists types in insertion order, jsdom's polyfill does not.
      assert.deepEqual(
        [...(start.dataTransfer?.types ?? [])].sort(),
        [
          // our default type
          elementAdapterNativeDataKey,
          // the newly added type
          'text/plain',
        ].sort(),
      );
      assert.deepEqual(ordered, ['draggable:preview']);
      ordered.length = 0;

      // finish the lift
      raf.step();

      assert.deepEqual(ordered, ['draggable:start', 'target(element):start']);

      // checking we can get the external data when a drop occurs
      const drop = new DragEvent('drop', {
        bubbles: true,
        cancelable: true,
      });
      A.dispatchEvent(drop);

      assert.strictEqual(
        start.dataTransfer?.getData('text/plain'),
        'External data',
      );
    });

    test('should only collect native data once during a drag', async function (assert) {
      const ordered: string[] = [];
      const push = (value: string) => () => ordered.push(value);
      const getInitialDataForExternal = spy(() => ({ 'text/plain': 'Alex' }));
      const firstInput: Input = {
        ...getDefaultInput(),
        pageX: 5,
      };
      // [draggableEl, A] = getBubbleOrderedTree(): draggableEl is a child of A
      await render(
        <template>
          <div data-test="A" {{dropTargetForElements}}>
            <div
              data-test="draggable"
              {{draggable
                getInitialDataForExternal=getInitialDataForExternal
                onGenerateDragPreview=(push "draggable:preview")
                onDragStart=(push "draggable:start")
                onDrag=(push "draggable:drag")
                onDropTargetChange=(push "draggable:change")
                onDrop=(push "draggable:drop")
              }}
            ></div>
          </div>
        </template>,
      );
      const draggableEl = byTest('draggable');
      const A = byTest('A');

      fireEvent.dragStart(draggableEl, firstInput);

      assert.deepEqual(ordered, ['draggable:preview']);
      ordered.length = 0;
      assert.true(getInitialDataForExternal.called);

      raf.step();

      assert.deepEqual(ordered, ['draggable:start']);
      ordered.length = 0;

      // Dragging over A
      fireEvent.dragOver(A);
      // not called until the next frame
      assert.deepEqual(ordered, []);
      raf.step();
      assert.deepEqual(ordered, ['draggable:drag']);
      ordered.length = 0;

      // Leaving A
      fireEvent.dragEnter(document.body);
      assert.deepEqual(ordered, ['draggable:change']);
      ordered.length = 0;

      // cancelling drag
      userEvent.cancel();
      assert.deepEqual(ordered, ['draggable:drop']);

      // getData only ever called once
      calledTimes(assert, getInitialDataForExternal, 1);
    });

    test('should not request native data from non-dragging draggables', async function (assert) {
      const getDataA = spy(() => ({ name: 'A' }));
      const getDataB = spy(() => ({ name: 'B' }));

      await render(
        <template>
          <div
            data-test="A"
            {{draggable getInitialDataForExternal=getDataA}}
          ></div>
          <div
            data-test="B"
            {{draggable getInitialDataForExternal=getDataB}}
          ></div>
        </template>,
      );

      userEvent.lift(byTest('A'));

      calledTimes(assert, getDataA, 1);
      assert.false(getDataB.called);
    });
  },
);
