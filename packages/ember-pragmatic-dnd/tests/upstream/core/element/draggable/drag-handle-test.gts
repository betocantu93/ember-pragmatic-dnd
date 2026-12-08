// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/draggable/drag-handle.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { draggable } from '#src/index.ts';
import {
  anyFunction,
  byTest,
  calledWith,
  fireEvent,
  getEmptyHistory,
  Ref,
  ref,
  setElementFromPoint,
  setupPdnd,
  spy,
} from '../../../../helpers/pdnd.ts';

module('upstream | element/draggable/drag-handle', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  let cleanup: (() => void) | undefined;
  hooks.afterEach(() => {
    cleanup?.();
    cleanup = undefined;
  });

  test('should allow dragging from the drag handle when the drag handle is the same element as the draggable', async function (assert) {
    const onGenerateDragPreview = spy();
    // Ember: the handle is passed as a tracked ref filled by `{{ref}}` on the same element.
    const handle = new Ref();
    await render(
      <template>
        <div
          data-test="parent"
          {{ref handle}}
          {{draggable
            dragHandle=handle.current
            onGenerateDragPreview=onGenerateDragPreview
          }}
        ></div>
      </template>,
    );
    const parent = byTest('parent');
    cleanup = setElementFromPoint(parent);

    fireEvent.dragStart(parent);

    calledWith(assert, onGenerateDragPreview, {
      location: getEmptyHistory(),
      source: {
        data: {},
        dragHandle: parent,
        element: parent,
      },
      nativeSetDragImage: anyFunction,
    });
  });

  test('should allow dragging if dragging from a child drag handle element', async function (assert) {
    const onGenerateDragPreview = spy();
    const handle = new Ref();
    await render(
      <template>
        <div
          data-test="parent"
          {{draggable
            dragHandle=handle.current
            onGenerateDragPreview=onGenerateDragPreview
          }}
        >
          <div data-test="dragHandle" {{ref handle}}></div>
        </div>
      </template>,
    );
    const parent = byTest('parent');
    const dragHandle = byTest('dragHandle');
    cleanup = setElementFromPoint(dragHandle);

    fireEvent.dragStart(parent);

    calledWith(assert, onGenerateDragPreview, {
      location: getEmptyHistory(),
      source: {
        data: {},
        dragHandle: dragHandle,
        element: parent,
      },
      nativeSetDragImage: anyFunction,
    });
  });

  test('should allow dragging from the child of a drag handle', async function (assert) {
    const onGenerateDragPreview = spy();
    const handle = new Ref();
    await render(
      <template>
        <div
          data-test="draggable"
          {{draggable
            dragHandle=handle.current
            onGenerateDragPreview=onGenerateDragPreview
          }}
        >
          <div data-test="dragHandle" {{ref handle}}>
            <div data-test="dragHandleChild"></div>
          </div>
        </div>
      </template>,
    );
    const draggableEl = byTest('draggable');
    const dragHandle = byTest('dragHandle');
    cleanup = setElementFromPoint(byTest('dragHandleChild'));

    fireEvent.dragStart(draggableEl);

    calledWith(assert, onGenerateDragPreview, {
      location: getEmptyHistory(),
      source: {
        data: {},
        dragHandle: dragHandle,
        element: draggableEl,
      },
      nativeSetDragImage: anyFunction,
    });
  });

  test('should not allow dragging if not dragging from the drag handle', async function (assert) {
    const onGenerateDragPreview = spy();
    const handle = new Ref();
    await render(
      <template>
        <div
          data-test="parent"
          {{draggable
            dragHandle=handle.current
            onGenerateDragPreview=onGenerateDragPreview
          }}
        >
          <div {{ref handle}}>
            <div></div>
          </div>
        </div>
      </template>,
    );
    const parent = byTest('parent');
    // not using the drag handle
    cleanup = setElementFromPoint(parent);

    fireEvent.dragStart(parent);

    assert.false(onGenerateDragPreview.called);
  });
});
