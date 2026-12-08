// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/draggable/get-initial-data.spec.ts (see tests/upstream/README.md).
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { draggable, dropTargetForElements } from '#src/index.ts';
import type { Input } from '@atlaskit/pragmatic-drag-and-drop/types';
import {
  calledTimes,
  fireEvent,
  getDefaultInput,
  raf,
  setupPdnd,
  spy,
  userEvent,
} from '../../../../helpers/pdnd.ts';

const el = (selector: string) =>
  document.querySelector(`[data-test="${selector}"]`) as HTMLElement;

module('upstream | element/draggable/get-initial-data', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('should only collect data once during a drag', async function (assert) {
    const ordered: string[] = [];
    const getInitialData = spy(() => ({ name: 'Alex' }));
    const firstInput: Input = { ...getDefaultInput(), pageX: 5 };
    const push = (value: string) => () => ordered.push(value);

    // [draggableEl, A] = getBubbleOrderedTree(): draggableEl is a child of A
    await render(
      <template>
        <div data-test="A" {{dropTargetForElements}}>
          <div
            data-test="draggable"
            {{draggable
              getInitialData=getInitialData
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
    const draggableEl = el('draggable');
    const A = el('A');

    fireEvent.dragStart(draggableEl, firstInput);

    assert.deepEqual(ordered, ['draggable:preview']);
    ordered.length = 0;
    assert.true(getInitialData.called);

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
    calledTimes(assert, getInitialData, 1);
  });

  test('should not request data from non-dragging draggables', async function (assert) {
    const getDataA = spy(() => ({ name: 'A' }));
    const getDataB = spy(() => ({ name: 'B' }));

    await render(
      <template>
        <div data-test="A" {{draggable getInitialData=getDataA}}></div>
        <div data-test="B" {{draggable getInitialData=getDataB}}></div>
      </template>,
    );

    userEvent.lift(el('A'));

    calledTimes(assert, getDataA, 1);
    assert.false(getDataB.called);
  });
});
