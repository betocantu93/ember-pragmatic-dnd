// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/draggable/conditional-dragging.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { draggable, dropTargetForElements } from '#src/index.ts';
import { byTest, fireEvent, setupPdnd, spy } from '../../../../helpers/pdnd.ts';

const no = () => false;

module('upstream | element/draggable/conditional-dragging', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('should be possible to opt out of a drag', async function (assert) {
    const onGenerateDragPreview = spy();
    await render(
      <template>
        <div
          data-test="target"
          {{draggable onGenerateDragPreview=onGenerateDragPreview canDrag=no}}
        ></div>
      </template>,
    );

    fireEvent.dragStart(byTest('target'));

    assert.false(onGenerateDragPreview.called);
  });

  test('should not drag a parent when child is opting out of a drag', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    await render(
      <template>
        <div
          data-test="parent"
          {{draggable onGenerateDragPreview=(push "parent:preview")}}
        >
          <div
            data-test="child"
            {{draggable
              onGenerateDragPreview=(push "child:preview")
              canDrag=no
            }}
          ></div>
        </div>
      </template>,
    );

    fireEvent.dragStart(byTest('child'));

    assert.deepEqual(ordered, []);
  });

  test('should allow a parent to drag when a child opts out of dragging altogether!', async function (assert) {
    // This test doesn't really exercise much, but it does validate this:
    // https://twitter.com/alexandereardon/status/1531058393837752321
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    await render(
      <template>
        <div
          data-test="parent"
          {{draggable onGenerateDragPreview=(push "parent:preview")}}
        >
          <div></div>
        </div>
      </template>,
    );

    fireEvent.dragStart(byTest('parent'));

    assert.deepEqual(ordered, ['parent:preview']);
  });

  test('should not try to collect draggable data when opting out of a drag', async function (assert) {
    const onGenerateDragPreview = spy();
    const getData = spy();
    await render(
      <template>
        <div
          data-test="target"
          {{draggable
            onGenerateDragPreview=onGenerateDragPreview
            getInitialData=getData
            canDrag=no
          }}
        ></div>
      </template>,
    );

    fireEvent.dragStart(byTest('target'));

    assert.false(getData.called);
    assert.false(onGenerateDragPreview.called);
  });

  test('should not try to collect drop target data when opting out of a drag', async function (assert) {
    const onGenerateDragPreview = spy();
    const getDropTargetData = spy();
    await render(
      <template>
        <div
          data-test="target"
          {{draggable onGenerateDragPreview=onGenerateDragPreview canDrag=no}}
          {{dropTargetForElements getData=getDropTargetData}}
        ></div>
      </template>,
    );

    fireEvent.dragStart(byTest('target'));

    assert.false(getDropTargetData.called);
    assert.false(onGenerateDragPreview.called);
  });
});
