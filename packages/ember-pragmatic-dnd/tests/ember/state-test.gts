// Tests for the Ember layer (not ported from upstream): tracked state filled via `state=` and
// `monitorForElements()`, live args, and registration lifetime.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
  DraggableState,
  DropTargetState,
} from '#src/index.ts';
import {
  byTest,
  calledTimes,
  fireEvent,
  raf,
  setupPdnd,
  spy,
  testOwner,
  userEvent,
} from '../helpers/pdnd.ts';

/** Records attribute mutations on `element` (a re-registration removes and re-adds them). */
function watchAttribute(
  element: Element,
  attribute: string,
): () => MutationRecord[] {
  const observer = new MutationObserver(() => {});
  observer.observe(element, { attributes: true, attributeFilter: [attribute] });
  return () => {
    const records = observer.takeRecords();
    observer.disconnect();
    return records;
  };
}

module('ember | state', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('DraggableState: idle -> preview -> dragging -> idle', async function (assert) {
    const dragState = new DraggableState<{ id: string }>();
    const getInitialData = () => ({ id: 'card-1' });
    await render(
      <template>
        <div
          data-test="draggable"
          {{draggable getInitialData=getInitialData state=dragState}}
        >{{dragState.status}}</div>
        <div data-test="target" {{dropTargetForElements}}></div>
      </template>,
    );
    const element = byTest('draggable');

    assert.strictEqual(dragState.status, 'idle');
    assert.false(dragState.isDragging);
    assert.strictEqual(dragState.data, null);

    fireEvent.dragStart(element);
    assert.strictEqual(
      dragState.status,
      'preview',
      'preview during onGenerateDragPreview',
    );
    assert.true(dragState.isDragging);
    assert.deepEqual(dragState.data, { id: 'card-1' });

    raf.step();
    assert.strictEqual(
      dragState.status,
      'dragging',
      'dragging after onDragStart',
    );
    await settled();
    assert
      .dom(element)
      .hasText('dragging', 'the template re-renders from tracked state');

    fireEvent.dragEnter(byTest('target'));
    assert.deepEqual(
      dragState.dropTargets.map((t) => t.element),
      [byTest('target')],
      'drop targets updated on drop target change',
    );

    userEvent.drop(byTest('target'));
    assert.strictEqual(dragState.status, 'idle');
    assert.false(dragState.isDragging);
    assert.strictEqual(dragState.data, null);
    assert.deepEqual(dragState.dropTargets, []);
    assert.strictEqual(dragState.location, null);
    await settled();
    assert.dom(element).hasText('idle');
  });

  test('DraggableState: user callbacks are still called', async function (assert) {
    const dragState = new DraggableState();
    const onDragStart = spy();
    const onDrop = spy();
    await render(
      <template>
        <div
          data-test="draggable"
          {{draggable state=dragState onDragStart=onDragStart onDrop=onDrop}}
        ></div>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    calledTimes(assert, onDragStart, 1);
    userEvent.cancel();
    calledTimes(assert, onDrop, 1);
    assert.strictEqual(dragState.status, 'idle');
  });

  test('DropTargetState: isDraggedOver and isInnermost with nested targets', async function (assert) {
    const outer = new DropTargetState();
    const inner = new DropTargetState();
    await render(
      <template>
        <div data-test="draggable" {{draggable}}></div>
        <div data-test="outer" {{dropTargetForElements state=outer}}>
          <div data-test="inner" {{dropTargetForElements state=inner}}></div>
        </div>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.false(outer.isDraggedOver);
    assert.false(inner.isDraggedOver);

    // [] -> [inner, outer]
    fireEvent.dragEnter(byTest('inner'));
    assert.true(inner.isDraggedOver);
    assert.true(inner.isInnermost);
    assert.true(outer.isDraggedOver);
    assert.false(outer.isInnermost);
    assert.strictEqual(inner.source?.element, byTest('draggable'));
    assert.strictEqual(inner.dropEffect, 'move');

    // [inner, outer] -> [outer]
    fireEvent.dragEnter(byTest('outer'));
    assert.false(inner.isDraggedOver, 'inner reset on leave');
    assert.false(inner.isInnermost);
    assert.strictEqual(inner.source, null);
    assert.strictEqual(inner.data, null);
    assert.strictEqual(inner.dropEffect, null);
    assert.true(outer.isDraggedOver);
    assert.true(outer.isInnermost, 'outer is now the innermost target');

    // [outer] -> []
    fireEvent.dragEnter(document.body);
    assert.false(outer.isDraggedOver, 'outer reset on leave');
    assert.false(outer.isInnermost);
    assert.strictEqual(outer.source, null);
  });

  test('DropTargetState: data is only replaced when a value changed, and reset on drop', async function (assert) {
    const targetState = new DropTargetState<{ index: number }>();
    let index = 0;
    const getData = () => ({ index });
    await render(
      <template>
        <div data-test="draggable" {{draggable}}></div>
        <div
          data-test="target"
          {{dropTargetForElements getData=getData state=targetState}}
        ></div>
      </template>,
    );
    const target = byTest('target');

    userEvent.lift(byTest('draggable'));
    fireEvent.dragEnter(target);
    const first = targetState.data;
    assert.deepEqual(first, { index: 0 });

    // same values: the tracked `data` keeps its identity (no invalidation)
    fireEvent.dragOver(target);
    raf.step();
    assert.strictEqual(
      targetState.data,
      first,
      'unchanged data is not replaced',
    );

    // a value changed: replaced
    index = 1;
    fireEvent.dragOver(target);
    raf.step();
    assert.notStrictEqual(targetState.data, first);
    assert.deepEqual(targetState.data, { index: 1 });

    userEvent.drop(target);
    assert.false(targetState.isDraggedOver, 'reset on drop');
    assert.strictEqual(targetState.data, null);
    assert.strictEqual(targetState.source, null);
  });

  test('MonitorState: follows the drag', async function (assert) {
    const owner = testOwner();
    const monitor = monitorForElements(owner);
    const getInitialData = () => ({ id: 'a' });
    await render(
      <template>
        <div
          data-test="draggable"
          {{draggable getInitialData=getInitialData}}
        ></div>
        <div data-test="target" {{dropTargetForElements}}></div>
      </template>,
    );

    assert.false(monitor.isDragging);
    assert.strictEqual(monitor.source, null);

    fireEvent.dragStart(byTest('draggable'));
    assert.true(monitor.isDragging, 'dragging from onGenerateDragPreview');
    assert.deepEqual(monitor.source?.data, { id: 'a' });
    assert.deepEqual(monitor.dropTargets, []);
    raf.step();

    fireEvent.dragEnter(byTest('target'));
    assert.deepEqual(
      monitor.dropTargets.map((t) => t.element),
      [byTest('target')],
    );
    assert.deepEqual(
      monitor.location?.current.dropTargets,
      monitor.dropTargets,
    );

    userEvent.drop(byTest('target'));
    assert.false(monitor.isDragging);
    assert.strictEqual(monitor.source, null);
    assert.deepEqual(monitor.dropTargets, []);
    assert.strictEqual(monitor.location, null);
  });

  test('changing a modifier arg uses the new value without re-registering', async function (assert) {
    class LiveArgs {
      @tracked getInitialData = () => ({ version: 1 });
      @tracked getData = () => ({ target: 1 });
    }
    const live = new LiveArgs();
    const onDrop = spy();
    await render(
      <template>
        <div
          data-test="draggable"
          {{draggable getInitialData=live.getInitialData onDrop=onDrop}}
        ></div>
        <div
          data-test="target"
          {{dropTargetForElements getData=live.getData}}
        ></div>
      </template>,
    );
    const element = byTest('draggable');
    const target = byTest('target');
    const draggableMutations = watchAttribute(element, 'draggable');
    const targetMutations = watchAttribute(
      target,
      'data-drop-target-for-element',
    );

    live.getInitialData = () => ({ version: 2 });
    live.getData = () => ({ target: 2 });
    await settled();

    userEvent.lift(element);
    fireEvent.dragEnter(target);
    userEvent.drop(target);

    const payload = onDrop.lastCall?.[0] as {
      source: { data: unknown };
      location: { current: { dropTargets: { data: unknown }[] } };
    };
    assert.deepEqual(
      payload.source.data,
      { version: 2 },
      'new getInitialData used',
    );
    assert.deepEqual(
      payload.location.current.dropTargets[0]?.data,
      { target: 2 },
      'new getData used',
    );
    assert.deepEqual(draggableMutations(), [], 'draggable not re-registered');
    assert.deepEqual(targetMutations(), [], 'drop target not re-registered');
  });

  test('removing the element unregisters it', async function (assert) {
    class Shown {
      @tracked value = true;
    }
    const shown = new Shown();
    const onGenerateDragPreview = spy();
    const onDragEnter = spy();
    await render(
      <template>
        {{#if shown.value}}
          <div
            data-test="draggable"
            {{draggable onGenerateDragPreview=onGenerateDragPreview}}
          ></div>
          <div
            data-test="target"
            {{dropTargetForElements onDragEnter=onDragEnter}}
          ></div>
        {{/if}}
        <div data-test="other" {{draggable}}></div>
      </template>,
    );
    const element = byTest('draggable');
    const target = byTest('target');
    assert.dom(element).hasAttribute('draggable', 'true');
    assert.dom(target).hasAttribute('data-drop-target-for-element');

    shown.value = false;
    await settled();

    assert.dom(element).doesNotHaveAttribute('draggable');
    assert.dom(target).doesNotHaveAttribute('data-drop-target-for-element');

    // Put the removed elements back by hand: they no longer take part in drags.
    document.body.append(element, target);
    try {
      fireEvent.dragStart(element);
      raf.step();
      assert.false(
        onGenerateDragPreview.called,
        'removed draggable gets no events',
      );

      userEvent.cancel();
      userEvent.lift(byTest('other'));
      fireEvent.dragEnter(target);
      assert.false(onDragEnter.called, 'removed drop target gets no events');
    } finally {
      element.remove();
      target.remove();
    }
  });
});
