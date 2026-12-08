// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/draggable/custom-drag-preview.spec.ts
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
  raf,
  setupPdnd,
  spy,
  spyOn,
} from '../../../../helpers/pdnd.ts';

module('upstream | element/draggable/custom-drag-preview', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('should be possible to modify the element during the "dragstart" event in order to customise the drag preview', async function (assert) {
    const onGenerateDragPreview = spy();
    const onDragStart = spy();
    await render(
      <template>
        <div
          data-test="element"
          {{draggable
            onGenerateDragPreview=onGenerateDragPreview
            onDragStart=onDragStart
          }}
        ></div>
      </template>,
    );
    const element = byTest('element');

    // let's start this drag!
    fireEvent.dragStart(element);
    // onGenerateDragPreview called synchronously so we can impact the drag preview
    // https://twitter.com/alexandereardon/status/1510826920023248900
    calledWith(assert, onGenerateDragPreview, {
      location: getEmptyHistory(),
      source: {
        data: {},
        dragHandle: null,
        // dragging element provided so that user can modify
        element: element,
      },
      nativeSetDragImage: anyFunction,
    });
    assert.false(onDragStart.called);

    // After a frame the `onDragStart` event will occur where consumers can cleanup their changes
    raf.step();

    calledWith(assert, onDragStart, {
      location: getEmptyHistory(),
      source: {
        data: {},
        dragHandle: null,
        // dragging element provided so that user can modify
        element: element,
      },
    });
  });

  test('should be possible to use the native "setDragImage" function', async function (assert) {
    const onGenerateDragPreview = spy();
    const onDragStart = spy();
    const { spy: nativeSetDragImageSpy, restore } = spyOn(
      DataTransfer.prototype,
      'setDragImage',
    );

    try {
      await render(
        <template>
          <div
            data-test="element"
            {{draggable
              onGenerateDragPreview=onGenerateDragPreview
              onDragStart=onDragStart
            }}
          ></div>
        </template>,
      );
      const element = byTest('element');

      // let's start this drag!
      fireEvent.dragStart(element);

      // onGenerateDragPreview called synchronously so we can impact the drag preview
      // https://twitter.com/alexandereardon/status/1510826920023248900
      calledWith(assert, onGenerateDragPreview, {
        location: getEmptyHistory(),
        source: {
          data: {},
          dragHandle: null,
          // dragging element provided so that user can modify
          element: element,
        },
        nativeSetDragImage: anyFunction,
      });

      // should be provided with the native set drag image
      assert.false(nativeSetDragImageSpy.called);

      const args = [new Image(), 10, 15] as const;
      const payload = onGenerateDragPreview.calls[0]![0] as {
        nativeSetDragImage: (...a: typeof args) => void;
      };
      payload.nativeSetDragImage(...args);
      calledWith(assert, nativeSetDragImageSpy, ...args);
    } finally {
      restore();
    }
  });
});
