// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/drop-target/stickiness.spec.ts
//
// Ember: every upstream drop target here logs `<name>:start|update|leave|enter` (and the
// draggable `draggable:start|update`), so the registrations are the `<Target>` and `<Draggable>`
// components below, which render an element with our modifiers and those loggers. Where a spec
// passes a different `onDragStart`/`onDrag`, the test passes it to `<Target>`.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { concat } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import type { TOC } from '@ember/component/template-only';
import { draggable, dropTargetForElements } from '#src/index.ts';
import type { ElementDropTargetEventPayloadMap } from '#src/index.ts';
import {
  byTest,
  fireEvent,
  raf,
  setupPdnd,
  spy,
  userEvent,
} from '../../../../helpers/pdnd.ts';

let ordered: string[] = [];
const record = (value: string) => () => ordered.push(value);
const yes = () => true;
const no = () => false;
const isMounted = (unmounted?: boolean) => !unmounted;

type Payload<K extends keyof ElementDropTargetEventPayloadMap> =
  ElementDropTargetEventPayloadMap[K];

const Target: TOC<{
  Element: HTMLDivElement;
  Args: {
    name: string;
    getIsSticky?: () => boolean;
    canDrop?: () => boolean;
    getData?: () => Record<string, unknown>;
    onDragStart?: (args: Payload<'onDragStart'>) => void;
    onDrag?: (args: Payload<'onDrag'>) => void;
    /** Ember: upstream calls this drop target's cleanup while its element stays mounted. */
    unmounted?: boolean;
  };
  Blocks: { default: [] };
}> = <template>
  <div
    data-test={{@name}}
    {{(if
      (isMounted @unmounted)
      (modifier
        dropTargetForElements
        getIsSticky=@getIsSticky
        canDrop=@canDrop
        getData=@getData
        onDragStart=(if
          @onDragStart @onDragStart (record (concat @name ":start"))
        )
        onDrag=@onDrag
        onDropTargetChange=(record (concat @name ":update"))
        onDragLeave=(record (concat @name ":leave"))
        onDragEnter=(record (concat @name ":enter"))
      )
    )}}
  >{{yield}}</div>
</template>;

const Draggable = <template>
  <div
    data-test="draggable"
    {{draggable
      onDragStart=(record "draggable:start")
      onDropTargetChange=(record "draggable:update")
    }}
  ></div>
</template>;

class Mounted {
  @tracked unmounted = false;
}

module('upstream | element/drop-target/stickiness', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);
  hooks.beforeEach(() => {
    ordered = [];
  });

  test('[A(sticky)] -> [] = [A]', async function (assert) {
    await render(
      <template>
        <Target @name="a" @getIsSticky={{yes}}><Draggable /></Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'a:start']);
    ordered.length = 0;

    fireEvent.dragEnter(document.body);

    // no 'leave' events fired
    assert.deepEqual(ordered, []);
  });

  test('[B(sticky), A(sticky)] -> [] = [B, A]', async function (assert) {
    await render(
      <template>
        <Target @name="a" @getIsSticky={{yes}}>
          <Target @name="b" @getIsSticky={{yes}}><Draggable /></Target>
        </Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    fireEvent.dragEnter(document.body);

    assert.deepEqual(ordered, []);
  });

  test('[C, B(sticky), A(sticky)] -> [] = [B, A]', async function (assert) {
    await render(
      <template>
        <Target @name="a" @getIsSticky={{yes}}>
          <Target @name="b" @getIsSticky={{yes}}>
            <Target @name="c" @getIsSticky={{no}}><Draggable /></Target>
          </Target>
        </Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, [
      'draggable:start',
      'c:start',
      'b:start',
      'a:start',
    ]);
    ordered.length = 0;

    fireEvent.dragEnter(document.body);

    assert.deepEqual(ordered, [
      'draggable:update',
      'c:update',
      'c:leave',
      // not leaving b or a, but letting them know something changed
      'b:update',
      'a:update',
    ]);
  });

  test('[A(sticky)] -> [B] = [B]', async function (assert) {
    await render(
      <template>
        <Target @name="a" @getIsSticky={{yes}}><Draggable /></Target>
        <Target @name="b" />
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'a:start']);
    ordered.length = 0;

    fireEvent.dragEnter(byTest('b'));

    assert.deepEqual(ordered, [
      'draggable:update',
      'a:update',
      'a:leave',
      'b:update',
      'b:enter',
    ]);
  });

  test('[B(sticky), A] -> [A] = [B, A]', async function (assert) {
    await render(
      <template>
        <Target @name="a">
          <Target @name="b" @getIsSticky={{yes}}><Draggable /></Target>
        </Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    fireEvent.dragEnter(byTest('a'));

    assert.deepEqual(ordered, []);
  });

  test('[B, A(sticky)] -> [A] = [A]', async function (assert) {
    await render(
      <template>
        <Target @name="a" @getIsSticky={{yes}}>
          <Target @name="b"><Draggable /></Target>
        </Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    fireEvent.dragEnter(byTest('a'));

    assert.deepEqual(ordered, [
      'draggable:update',
      'b:update',
      'b:leave',
      'a:update',
    ]);
  });

  test('[B(sticky), A] -> [X] = [X]', async function (assert) {
    // (as upstream: A and B are both registered as sticky here)
    await render(
      <template>
        <Target @name="a" @getIsSticky={{yes}}>
          <Target @name="b" @getIsSticky={{yes}}><Draggable /></Target>
        </Target>
        <Target @name="x" @getIsSticky={{no}} />
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    fireEvent.dragEnter(byTest('x'));

    assert.deepEqual(ordered, [
      'draggable:update',
      'b:update',
      'b:leave',
      'a:update',
      'a:leave',
      'x:update',
      'x:enter',
    ]);
  });

  test('[B(sticky), A] -> [] = []', async function (assert) {
    await render(
      <template>
        <Target @name="a">
          <Target @name="b" @getIsSticky={{yes}}><Draggable /></Target>
        </Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    fireEvent.dragEnter(document.body);

    assert.deepEqual(ordered, [
      'draggable:update',
      'b:update',
      'b:leave',
      'a:update',
      'a:leave',
    ]);
  });

  test('[B(sticky), A(sticky)] -> [X] = [X]', async function (assert) {
    // (as upstream: A is registered without `getIsSticky` here, X as sticky)
    await render(
      <template>
        <Target @name="a">
          <Target @name="b" @getIsSticky={{yes}}><Draggable /></Target>
        </Target>
        <Target @name="x" @getIsSticky={{yes}} />
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    fireEvent.dragEnter(byTest('x'));

    assert.deepEqual(ordered, [
      'draggable:update',
      'b:update',
      'b:leave',
      'a:update',
      'a:leave',
      'x:update',
      'x:enter',
    ]);
  });

  test('A(sticky) -> [] (+ A not sticky) => []', async function (assert) {
    let isASticky: boolean = true;
    const getIsASticky = () => isASticky;
    await render(
      <template>
        <Target @name="a" @getIsSticky={{getIsASticky}}><Draggable /></Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'a:start']);
    ordered.length = 0;

    // first update: A is no longer sticky
    isASticky = false;
    fireEvent.dragEnter(document.body);
    assert.deepEqual(ordered, ['draggable:update', 'a:update', 'a:leave']);
  });

  test('[B(sticky), A(sticky)] -> [] (+ B not sticky) => [A]', async function (assert) {
    let isBSticky: boolean = true;
    const getIsBSticky = () => isBSticky;
    await render(
      <template>
        <Target @name="a" @getIsSticky={{yes}}>
          <Target @name="b" @getIsSticky={{getIsBSticky}}><Draggable /></Target>
        </Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    // Marking B as no longer sticky
    isBSticky = false;

    fireEvent.dragEnter(document.body);

    assert.deepEqual(ordered, [
      'draggable:update',
      'b:update',
      'b:leave',
      'a:update',
    ]);
  });

  test('[B(sticky), A(sticky)] -> [] (+ A not sticky) => []', async function (assert) {
    let isASticky: boolean = true;
    const getIsASticky = () => isASticky;
    await render(
      <template>
        <Target @name="a" @getIsSticky={{getIsASticky}}>
          <Target @name="b" @getIsSticky={{yes}}><Draggable /></Target>
        </Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    // Marking A as no longer sticky
    isASticky = false;

    fireEvent.dragEnter(document.body);

    assert.deepEqual(ordered, [
      'draggable:update',
      'b:update',
      'b:leave',
      'a:update',
      'a:leave',
    ]);
  });

  test('A(sticky) -> [] (+ A cannot drop) => []', async function (assert) {
    let canDropOnA: boolean = true;
    const canDrop = () => canDropOnA;
    await render(
      <template>
        <Target @name="a" @canDrop={{canDrop}} @getIsSticky={{yes}}><Draggable
          /></Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'a:start']);
    ordered.length = 0;

    // first update: A can no longer be dropped on
    canDropOnA = false;
    fireEvent.dragEnter(document.body);
    assert.deepEqual(ordered, ['draggable:update', 'a:update', 'a:leave']);
  });

  test('[B(sticky), A(sticky)] -> [] (+ B cannot drop) => [A]', async function (assert) {
    let canDropOnB: boolean = true;
    const canDrop = () => canDropOnB;
    await render(
      <template>
        <Target @name="a" @getIsSticky={{yes}}>
          <Target @name="b" @getIsSticky={{yes}} @canDrop={{canDrop}}><Draggable
            /></Target>
        </Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    // Can no longer drop on B
    canDropOnB = false;

    fireEvent.dragEnter(document.body);

    assert.deepEqual(ordered, [
      'draggable:update',
      'b:update',
      'b:leave',
      'a:update',
    ]);
  });

  test('[B(sticky), A(sticky)] -> [] (+ A cannot drop) => []', async function (assert) {
    let canDropOnA: boolean = true;
    const canDrop = () => canDropOnA;
    await render(
      <template>
        <Target @name="a" @getIsSticky={{yes}} @canDrop={{canDrop}}>
          <Target @name="b" @getIsSticky={{yes}}><Draggable /></Target>
        </Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    // Can no longer drop on A
    canDropOnA = false;

    fireEvent.dragEnter(document.body);

    assert.deepEqual(ordered, [
      'draggable:update',
      'b:update',
      'b:leave',
      'a:update',
      'a:leave',
    ]);
  });

  // Ember: upstream calls the drop target's cleanup mid-drag while its element stays in the
  // DOM; here the `{{dropTargetForElements}}` modifier is removed by a re-render (a conditional
  // modifier), which runs the same cleanup.
  test('A(sticky) -> [] (+ A unmounted) => []', async function (assert) {
    const a = new Mounted();
    await render(
      <template>
        <Target
          @name="a"
          @getIsSticky={{yes}}
          @unmounted={{a.unmounted}}
        ><Draggable /></Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'a:start']);
    ordered.length = 0;

    // A can no longer be dropped on

    a.unmounted = true;
    await settled();

    // first update: leave A

    fireEvent.dragEnter(document.body);
    assert.deepEqual(ordered, ['draggable:update']);
  });

  test('[B(sticky), A(sticky)] -> [] (+ B unmounted) => [A]', async function (assert) {
    const b = new Mounted();
    await render(
      <template>
        <Target @name="a" @getIsSticky={{yes}}>
          <Target
            @name="b"
            @getIsSticky={{yes}}
            @unmounted={{b.unmounted}}
          ><Draggable /></Target>
        </Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    // B is no longer a drop target
    b.unmounted = true;
    await settled();

    fireEvent.dragEnter(document.body);

    assert.deepEqual(ordered, ['draggable:update', 'a:update']);
  });

  test('[B(sticky), A(sticky)] -> [] (+ A unmounted) => []', async function (assert) {
    const a = new Mounted();
    await render(
      <template>
        <Target @name="a" @getIsSticky={{yes}} @unmounted={{a.unmounted}}>
          <Target @name="b" @getIsSticky={{yes}}><Draggable /></Target>
        </Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    // B is no longer a drop target
    a.unmounted = true;
    await settled();

    fireEvent.dragEnter(document.body);

    assert.deepEqual(ordered, ['draggable:update', 'b:update', 'b:leave']);
  });

  test('should not recalculate the latest data for sticky records', async function (assert) {
    let count: number = 0;
    const getData = () => {
      ordered.push(`getData(${count++})`);
      return {};
    };
    await render(
      <template>
        <Target @name="a" @getIsSticky={{yes}} @getData={{getData}}><Draggable
          /></Target>
      </template>,
    );

    userEvent.lift(byTest('draggable'));

    assert.deepEqual(ordered, ['getData(0)', 'draggable:start', 'a:start']);
    ordered.length = 0;

    // first update: leave A

    fireEvent.dragEnter(document.body);
    assert.deepEqual(ordered, []);
  });

  test('should ensure drop target record has `isActiveDueToStickiness` set correctly', async function (assert) {
    const onDragStart = (args: Payload<'onDragStart'>) =>
      ordered.push(
        `a:start[isActiveDueToStickiness=${args.self.isActiveDueToStickiness}]`,
      );
    const onDrag = (args: Payload<'onDrag'>) =>
      ordered.push(
        `a:drag[isActiveDueToStickiness=${args.self.isActiveDueToStickiness}]`,
      );
    await render(
      <template>
        <Target
          @name="a"
          @getIsSticky={{yes}}
          @onDragStart={{onDragStart}}
          @onDrag={{onDrag}}
        >
          <Draggable />
        </Target>
      </template>,
    );
    const A = byTest('a');

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, [
      'draggable:start',
      'a:start[isActiveDueToStickiness=false]',
    ]);
    ordered.length = 0;

    // leaving A
    fireEvent.dragEnter(document.body);

    // no 'leave' events fired
    assert.deepEqual(ordered, []);

    // A drag outside of A
    fireEvent.dragOver(document.body);
    raf.step();

    assert.deepEqual(ordered, ['a:drag[isActiveDueToStickiness=true]']);
    ordered.length = 0;

    // re-entering A
    fireEvent.dragEnter(A);
    // no 'enter' events fired - already in A before due to stickiness
    assert.deepEqual(ordered, []);

    // A drag inside of A
    fireEvent.dragOver(A);
    raf.step();
    assert.deepEqual(ordered, ['a:drag[isActiveDueToStickiness=false]']);
  });

  test('should collect stickiness when needed', async function (assert) {
    const getIsASticky = spy(() => true);
    await render(
      <template>
        <Target
          @name="a"
          @getIsSticky={{getIsASticky}}
          @onDrag={{record "a:drag"}}
        >
          <Draggable />
        </Target>
        <Target @name="b" @onDrag={{record "b:drag"}} />
      </template>,
    );
    const A = byTest('a');
    const B = byTest('b');

    userEvent.lift(byTest('draggable'));
    assert.deepEqual(ordered, ['draggable:start', 'a:start']);
    // no need to check stickiness
    assert.false(getIsASticky.called);
    ordered.length = 0;

    // continuing to drag over A

    fireEvent.dragOver(A);
    raf.step();

    assert.deepEqual(ordered, ['a:drag']);
    // no need to check stickiness
    assert.false(getIsASticky.called);
    ordered.length = 0;

    // leaving A

    fireEvent.dragEnter(document.body);
    // no 'leave' events fired
    assert.deepEqual(ordered, []);
    // stickiness needed to be checked
    assert.true(getIsASticky.called);
    getIsASticky.reset();

    // continuing to be outside of A

    fireEvent.dragOver(document.body);
    raf.step();

    assert.deepEqual(ordered, ['a:drag']);
    // stickiness needed to be checked again
    assert.true(getIsASticky.called);
    getIsASticky.reset();
    ordered.length = 0;

    // Moving over B

    fireEvent.dragOver(B);
    // already over
    assert.deepEqual(ordered, [
      'draggable:update',
      'a:update',
      'a:leave',
      'b:update',
      'b:enter',
    ]);

    // stickiness for A not needed to be checked again
    assert.false(getIsASticky.called);
    getIsASticky.reset();
  });
});
