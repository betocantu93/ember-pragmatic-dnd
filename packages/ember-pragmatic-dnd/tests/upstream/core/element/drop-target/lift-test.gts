// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/drop-target/lift.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { draggable, dropTargetForElements } from '#src/index.ts';
import type { ElementDropTargetEventPayloadMap } from '#src/index.ts';
import type {
  DropTargetRecord,
  Input,
} from '@atlaskit/pragmatic-drag-and-drop/types';
import {
  anyFunction,
  byTest,
  calledTimes,
  calledWith,
  fireEvent,
  getDefaultInput,
  getInitialHistory,
  raf,
  Ref,
  ref,
  setElementFromPoint,
  setupPdnd,
  spy,
} from '../../../../helpers/pdnd.ts';

const move = () => 'move' as const;

module('upstream | element/drop-target/lift', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('should notify a drop target when a draggable is being lifted inside of it', async function (assert) {
    const onGenerateDragPreview = spy();
    const onDragStart = spy();
    const getInitialData = () => ({ hello: 'world' });
    const getData = () => ({ name: 'Alex' });

    await render(
      <template>
        <div
          data-test="dropTarget"
          {{dropTargetForElements
            onGenerateDragPreview=onGenerateDragPreview
            onDragStart=onDragStart
            getData=getData
            getDropEffect=move
          }}
        >
          <div
            data-test="element"
            {{draggable getInitialData=getInitialData}}
          ></div>
        </div>
      </template>,
    );
    const element = byTest('element');
    const dropTarget = byTest('dropTarget');

    fireEvent.dragStart(element);

    const self: DropTargetRecord = {
      element: dropTarget,
      data: { name: 'Alex' },
      dropEffect: 'move',
      isActiveDueToStickiness: false,
    };
    {
      const expected = {
        location: getInitialHistory([self]),
        source: {
          data: { hello: 'world' },
          dragHandle: null,
          element: element,
        },
        self,
        nativeSetDragImage: anyFunction,
      };
      calledTimes(assert, onGenerateDragPreview, 1);
      calledWith(assert, onGenerateDragPreview, expected);
      assert.false(onDragStart.called);
    }

    // After an animation frame the drag start event should be called
    raf.step();
    {
      const expected: ElementDropTargetEventPayloadMap['onDragStart'] = {
        location: getInitialHistory([self]),
        source: {
          data: { hello: 'world' },
          dragHandle: null,
          element: element,
        },
        self,
      };
      calledTimes(assert, onDragStart, 1);
      calledWith(assert, onDragStart, expected);
    }
  });

  test('should notify a drop target with the appropriate data', async function (assert) {
    const onGenerateDragPreview = spy();
    const draggableData = { hello: 'world' };
    const dropTargetData = { name: 'alex' };
    const getInitialData = () => draggableData;
    const getData = () => dropTargetData;
    const handle = new Ref();

    await render(
      <template>
        <div
          data-test="dropTarget"
          {{dropTargetForElements
            getData=getData
            onGenerateDragPreview=onGenerateDragPreview
          }}
        >
          <div
            data-test="element"
            {{draggable
              dragHandle=handle.current
              getInitialData=getInitialData
            }}
          >
            <div data-test="dragHandle" {{ref handle}}></div>
          </div>
        </div>
      </template>,
    );
    const element = byTest('element');
    const dragHandle = byTest('dragHandle');
    const restore = setElementFromPoint(dragHandle);

    try {
      fireEvent.dragStart(element);

      const self: DropTargetRecord = {
        element: byTest('dropTarget'),
        data: dropTargetData,
        dropEffect: 'move',
        isActiveDueToStickiness: false,
      };
      const expected = {
        location: getInitialHistory([self]),
        source: {
          data: draggableData,
          dragHandle: dragHandle,
          element: element,
        },
        nativeSetDragImage: anyFunction,
        self,
      };
      calledTimes(assert, onGenerateDragPreview, 1);
      calledWith(assert, onGenerateDragPreview, expected);
    } finally {
      restore();
    }
  });

  test('should notify a drop target when a draggable and drop target are the same element', async function (assert) {
    const onGenerateDragPreview = spy();

    await render(
      <template>
        <div
          data-test="element"
          {{draggable}}
          {{dropTargetForElements onGenerateDragPreview=onGenerateDragPreview}}
        ></div>
      </template>,
    );
    const element = byTest('element');

    fireEvent.dragStart(element);

    const self: DropTargetRecord = {
      element: element,
      data: {},
      dropEffect: 'move',
      isActiveDueToStickiness: false,
    };
    const expected = {
      location: getInitialHistory([self]),
      source: {
        data: {},
        dragHandle: null,
        element: element,
      },
      nativeSetDragImage: anyFunction,
      self,
    };
    calledTimes(assert, onGenerateDragPreview, 1);
    calledWith(assert, onGenerateDragPreview, expected);
  });

  test('should only collect data and dropEffect once from a drop target when lifting', async function (assert) {
    const onGenerateDragPreview = spy();
    const onDragStart = spy();
    const getData = spy(() => ({}));
    const getDropEffect = spy(() => 'move' as const);

    await render(
      <template>
        <div
          {{dropTargetForElements
            onGenerateDragPreview=onGenerateDragPreview
            onDragStart=onDragStart
            getData=getData
            getDropEffect=getDropEffect
          }}
        >
          <div data-test="element" {{draggable}}></div>
        </div>
      </template>,
    );

    fireEvent.dragStart(byTest('element'));

    calledTimes(assert, getData, 1);
    calledTimes(assert, getDropEffect, 1);
    getData.reset();
    getDropEffect.reset();
    calledTimes(assert, onGenerateDragPreview, 1);

    // After an animation frame the drag start event should be called
    raf.step();
    // `getData` and `getDropEffect` should not have been called again
    assert.false(getData.called);
    assert.false(getDropEffect.called);
    calledTimes(assert, onDragStart, 1);
  });

  test('should not notify drop targets that do not contain the draggable on lift', async function (assert) {
    const onGenerateDragPreview = spy();

    await render(
      <template>
        <div data-test="element" {{draggable}}></div>
        <div
          {{dropTargetForElements onGenerateDragPreview=onGenerateDragPreview}}
        ></div>
      </template>,
    );

    fireEvent.dragStart(byTest('element'));

    assert.false(onGenerateDragPreview.called);
  });

  test('should notify all drop target parents when a inner draggable is lifted', async function (assert) {
    const parentOnGenerateDragPreview = spy();
    const parentOnDragStart = spy();
    const grandParentOnGenerateDragPreview = spy();
    const grandParentOnDragStart = spy();
    const draggableData = () => ({ name: 'draggable' });
    const parentData = () => ({ name: 'parent' });
    const grandParentData = () => ({ name: 'grandParent' });

    await render(
      <template>
        <div
          data-test="grandParent"
          {{dropTargetForElements
            getData=grandParentData
            onGenerateDragPreview=grandParentOnGenerateDragPreview
            onDragStart=grandParentOnDragStart
          }}
        >
          <div
            data-test="parent"
            {{dropTargetForElements
              getData=parentData
              onGenerateDragPreview=parentOnGenerateDragPreview
              onDragStart=parentOnDragStart
            }}
          >
            <div
              data-test="element"
              {{draggable getInitialData=draggableData}}
            ></div>
          </div>
        </div>
      </template>,
    );
    const element = byTest('element');

    fireEvent.dragStart(element);

    const parentRecord: DropTargetRecord = {
      element: byTest('parent'),
      data: { name: 'parent' },
      dropEffect: 'move',
      isActiveDueToStickiness: false,
    };
    const grandParentRecord: DropTargetRecord = {
      element: byTest('grandParent'),
      data: { name: 'grandParent' },
      dropEffect: 'move',
      isActiveDueToStickiness: false,
    };
    {
      const expected = {
        location: getInitialHistory([parentRecord, grandParentRecord]),
        source: {
          data: { name: 'draggable' },
          dragHandle: null,
          element: element,
        },
        nativeSetDragImage: anyFunction,
        self: parentRecord,
      };
      calledWith(assert, parentOnGenerateDragPreview, expected);
      calledTimes(assert, parentOnGenerateDragPreview, 1);
    }
    {
      const expected = {
        location: getInitialHistory([parentRecord, grandParentRecord]),
        source: {
          data: { name: 'draggable' },
          dragHandle: null,
          element: element,
        },
        nativeSetDragImage: anyFunction,
        self: grandParentRecord,
      };
      calledWith(assert, grandParentOnGenerateDragPreview, expected);
      calledTimes(assert, grandParentOnGenerateDragPreview, 1);
    }

    // finish the lift
    raf.step();

    {
      const expected: ElementDropTargetEventPayloadMap['onDragStart'] = {
        location: getInitialHistory([parentRecord, grandParentRecord]),
        source: {
          data: { name: 'draggable' },
          dragHandle: null,
          element: element,
        },
        self: parentRecord,
      };
      calledWith(assert, parentOnDragStart, expected);
      calledTimes(assert, parentOnDragStart, 1);
    }
    {
      const expected: ElementDropTargetEventPayloadMap['onDragStart'] = {
        location: getInitialHistory([parentRecord, grandParentRecord]),
        source: {
          data: { name: 'draggable' },
          dragHandle: null,
          element: element,
        },
        self: grandParentRecord,
      };
      calledWith(assert, grandParentOnDragStart, expected);
      calledTimes(assert, grandParentOnDragStart, 1);
    }
  });

  test('should provide the getData and getDropEffect functions with information about the drag', async function (assert) {
    const getData = spy();
    const getDropEffect = spy(() => 'move' as const);
    await render(
      <template>
        <div
          data-test="dropTarget"
          {{dropTargetForElements getData=getData getDropEffect=getDropEffect}}
        >
          <div data-test="element" {{draggable}}></div>
        </div>
      </template>,
    );
    const element = byTest('element');
    const input: Input = getDefaultInput({ button: 2 });

    fireEvent.dragStart(element, input);

    const expected = {
      element: byTest('dropTarget'),
      input: input,
      source: {
        element: element,
        dragHandle: null,
        data: {},
      },
    };
    calledWith(assert, getData, expected);
    calledWith(assert, getDropEffect, expected);
  });

  test('should not trigger any non-lift events on lift', async function (assert) {
    const onGenerateDragPreview = spy();
    const onDragStart = spy();
    const onDrag = spy();
    const onDropTargetChange = spy();
    const onDrop = spy();
    const onDragEnter = spy();
    const onDragLeave = spy();

    await render(
      <template>
        <div
          data-test="element"
          {{draggable}}
          {{dropTargetForElements
            onGenerateDragPreview=onGenerateDragPreview
            onDragStart=onDragStart
            onDrag=onDrag
            onDropTargetChange=onDropTargetChange
            onDragEnter=onDragEnter
            onDragLeave=onDragLeave
            onDrop=onDrop
          }}
        ></div>
      </template>,
    );

    fireEvent.dragStart(byTest('element'));

    calledTimes(assert, onGenerateDragPreview, 1);
    assert.false(onDragStart.called);
    assert.false(onDrag.called);
    assert.false(onDropTargetChange.called);
    assert.false(onDragEnter.called);
    assert.false(onDragLeave.called);
    assert.false(onDrop.called);

    onGenerateDragPreview.reset();

    // After an animation frame the drag start event should be called
    raf.step();

    assert.false(onGenerateDragPreview.called);
    calledTimes(assert, onDragStart, 1);
    assert.false(onDrag.called);
    assert.false(onDropTargetChange.called);
    assert.false(onDragEnter.called);
    assert.false(onDragLeave.called);
    assert.false(onDrop.called);
  });
});
