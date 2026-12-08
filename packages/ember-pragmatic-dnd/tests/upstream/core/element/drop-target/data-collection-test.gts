// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/drop-target/data-collection.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { draggable, dropTargetForElements } from '#src/index.ts';
import type { ElementDropTargetGetFeedbackArgs } from '#src/index.ts';
import type { DropTargetAllowedDropEffect } from '@atlaskit/pragmatic-drag-and-drop/types';
import {
  byTest,
  calledWith,
  fireEvent,
  getDefaultInput,
  raf,
  setupPdnd,
  spy,
  userEvent,
} from '../../../../helpers/pdnd.ts';

module('upstream | element/drop-target/data-collection', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('should recollect data and dropEffect during a drag', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);

    const canDrop = spy(
      (() => {
        let count = 0;
        return () => {
          ordered.push(`canDrop():${count++}`);
          return true;
        };
      })(),
    );

    const getData = spy(
      (() => {
        let count = 0;
        return () => {
          const result = count++;
          ordered.push(`getData():${result}`);
          return {
            count: result,
          };
        };
      })(),
    );

    const getDropEffect = spy(
      (() => {
        let count = 0;
        return (): DropTargetAllowedDropEffect => {
          ordered.push(`getDropEffect():${count++}`);
          return 'move';
        };
      })(),
    );

    const getIsSticky = spy(
      (() => {
        let count = 0;
        return () => {
          ordered.push(`getIsSticky():${count++}`);
          return true;
        };
      })(),
    );

    await render(
      <template>
        <div
          data-test="A"
          {{dropTargetForElements
            canDrop=canDrop
            getData=getData
            getDropEffect=getDropEffect
            getIsSticky=getIsSticky
            onDragStart=(push "a:start")
            onDrag=(push "a:drag")
          }}
        >
          <div
            data-test="draggable"
            {{draggable
              onDragStart=(push "draggable:start")
              onDrag=(push "draggable:drag")
            }}
          ></div>
        </div>
      </template>,
    );
    const A = byTest('A');
    const draggableEl = byTest('draggable');

    userEvent.lift(draggableEl, getDefaultInput({ pageX: 10 }));

    assert.deepEqual(ordered, [
      'canDrop():0',
      'getData():0',
      'getDropEffect():0',
      'draggable:start',
      'a:start',
    ]);
    ordered.length = 0;
    {
      const expected: ElementDropTargetGetFeedbackArgs = {
        element: A,
        input: getDefaultInput({ pageX: 10 }),
        source: {
          element: draggableEl,
          dragHandle: null,
          data: {},
        },
      };
      calledWith(assert, canDrop, expected);
      calledWith(assert, getData, expected);
      calledWith(assert, getDropEffect, expected);
      // getIsSticky() is only called if trying to figure out whether to
      // make a drop target sticky
      assert.false(getIsSticky.called);
      canDrop.reset();
      getData.reset();
      getDropEffect.reset();
      getIsSticky.reset();
    }

    fireEvent.dragOver(A, getDefaultInput({ pageX: 25 }));
    raf.step();

    assert.deepEqual(ordered, [
      'canDrop():1',
      'getData():1',
      'getDropEffect():1',
      'draggable:drag',
      'a:drag',
    ]);
    {
      const expected: ElementDropTargetGetFeedbackArgs = {
        element: A,
        input: getDefaultInput({ pageX: 25 }),
        source: {
          element: draggableEl,
          dragHandle: null,
          data: {},
        },
      };
      calledWith(assert, canDrop, expected);
      calledWith(assert, getData, expected);
      calledWith(assert, getDropEffect, expected);
      // getIsSticky() is only called if trying to figure out whether to
      // make a drop target sticky
      assert.false(getIsSticky.called);
    }
  });
});
