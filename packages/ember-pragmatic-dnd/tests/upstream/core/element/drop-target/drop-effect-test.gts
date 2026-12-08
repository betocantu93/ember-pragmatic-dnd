// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/drop-target/drop-effect.spec.ts
//
// Ember: events are built with `dragEvent()`: a `DragEvent` with a `dataTransfer` (jsdom's
// polyfill adds one to `new DragEvent(type)`, real browsers do not) whose `dropEffect` keeps what
// upstream writes (Chrome ignores `dropEffect` writes outside of a real drag; jsdom keeps them).
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { draggable, dropTargetForElements } from '#src/index.ts';
import type { DropTargetAllowedDropEffect } from '@atlaskit/pragmatic-drag-and-drop/types';
import { byTest, dragEvent, raf, setupPdnd } from '../../../../helpers/pdnd.ts';

function getChangingEffects(...effects: DropTargetAllowedDropEffect[]) {
  let index = 0;
  return function getDropEffect(): DropTargetAllowedDropEffect {
    const effect = effects[index];
    if (!effect) throw new Error(`no effect for index found ${index}`);
    index++;
    return effect;
  };
}

const effect = (value: DropTargetAllowedDropEffect) => () => value;

module('upstream | element/drop-target/drop-effect', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('[] -> none', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    await render(
      <template>
        <div
          data-test="draggable"
          {{draggable onGenerateDragPreview=(push "preview")}}
        ></div>
      </template>,
    );

    const event = dragEvent('dragstart');
    byTest('draggable').dispatchEvent(event);

    assert.deepEqual(ordered, ['preview']);

    assert.strictEqual(event.dataTransfer?.dropEffect, 'none');
  });

  test('[A(default: move)] -> move', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    await render(
      <template>
        <div {{dropTargetForElements onGenerateDragPreview=(push "a:preview")}}>
          <div
            data-test="draggable"
            {{draggable onGenerateDragPreview=(push "draggable:preview")}}
          ></div>
        </div>
      </template>,
    );

    const event = dragEvent('dragstart');
    byTest('draggable').dispatchEvent(event);

    assert.deepEqual(ordered, ['draggable:preview', 'a:preview']);

    assert.strictEqual(event.dataTransfer?.dropEffect, 'move');
  });

  test('[A(copy)] -> copy', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    await render(
      <template>
        <div
          {{dropTargetForElements
            onGenerateDragPreview=(push "a:preview")
            getDropEffect=(effect "copy")
          }}
        >
          <div
            data-test="draggable"
            {{draggable onGenerateDragPreview=(push "draggable:preview")}}
          ></div>
        </div>
      </template>,
    );

    const event = dragEvent('dragstart');
    byTest('draggable').dispatchEvent(event);

    assert.deepEqual(ordered, ['draggable:preview', 'a:preview']);

    assert.strictEqual(event.dataTransfer?.dropEffect, 'copy');
  });

  test('[B(link), A(copy)] -> link', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    await render(
      <template>
        <div
          {{dropTargetForElements
            onGenerateDragPreview=(push "a:preview")
            getDropEffect=(effect "copy")
          }}
        >
          <div
            {{dropTargetForElements
              onGenerateDragPreview=(push "b:preview")
              getDropEffect=(effect "link")
            }}
          >
            <div
              data-test="draggable"
              {{draggable onGenerateDragPreview=(push "draggable:preview")}}
            ></div>
          </div>
        </div>
      </template>,
    );

    const event = dragEvent('dragstart');
    byTest('draggable').dispatchEvent(event);

    assert.deepEqual(ordered, ['draggable:preview', 'b:preview', 'a:preview']);

    assert.strictEqual(event.dataTransfer?.dropEffect, 'link');
  });

  test('[B(default: move), A(copy)] -> move', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    await render(
      <template>
        <div
          {{dropTargetForElements
            onGenerateDragPreview=(push "a:preview")
            getDropEffect=(effect "copy")
          }}
        >
          <div
            {{dropTargetForElements onGenerateDragPreview=(push "b:preview")}}
          >
            <div
              data-test="draggable"
              {{draggable onGenerateDragPreview=(push "draggable:preview")}}
            ></div>
          </div>
        </div>
      </template>,
    );

    const event = dragEvent('dragstart');
    byTest('draggable').dispatchEvent(event);

    assert.deepEqual(ordered, ['draggable:preview', 'b:preview', 'a:preview']);

    assert.strictEqual(event.dataTransfer?.dropEffect, 'move');
  });

  test('[B(link), A(copy)] => C[copy] -> copy', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    const getDropEffectB = getChangingEffects('link', 'copy');
    await render(
      <template>
        <div
          {{dropTargetForElements
            onDragStart=(push "a:start")
            onGenerateDragPreview=(push "a:preview")
            getDropEffect=(effect "copy")
            onDropTargetChange=(push "a:update")
            onDragEnter=(push "a:enter")
            onDragLeave=(push "a:leave")
          }}
        >
          <div
            {{dropTargetForElements
              onDragStart=(push "b:start")
              onGenerateDragPreview=(push "b:preview")
              getDropEffect=getDropEffectB
              onDropTargetChange=(push "b:update")
              onDragEnter=(push "b:enter")
              onDragLeave=(push "b:leave")
            }}
          >
            <div
              data-test="draggable"
              {{draggable
                onDragStart=(push "draggable:start")
                onGenerateDragPreview=(push "draggable:preview")
                onDropTargetChange=(push "draggable:update")
              }}
            ></div>
          </div>
        </div>
        <div
          data-test="C"
          {{dropTargetForElements
            onDragStart=(push "c:start")
            onGenerateDragPreview=(push "c:preview")
            getDropEffect=(effect "copy")
            onDropTargetChange=(push "c:update")
            onDragEnter=(push "c:enter")
            onDragLeave=(push "c:leave")
          }}
        ></div>
      </template>,
    );

    const dragStart = dragEvent('dragstart');
    byTest('draggable').dispatchEvent(dragStart);

    assert.deepEqual(ordered, ['draggable:preview', 'b:preview', 'a:preview']);
    ordered.length = 0;

    // initial 'B'
    assert.strictEqual(dragStart.dataTransfer?.dropEffect, 'link');

    // finish lift
    raf.step();
    assert.deepEqual(ordered, ['draggable:start', 'b:start', 'a:start']);
    ordered.length = 0;

    const dragEnter = dragEvent('dragenter');
    byTest('C').dispatchEvent(dragEnter);

    // 'C' drop effect
    assert.strictEqual(dragEnter.dataTransfer?.dropEffect, 'copy');

    assert.deepEqual(ordered, [
      'draggable:update',
      'b:update',
      'b:leave',
      'a:update',
      'a:leave',
      'c:update',
      'c:enter',
    ]);
  });

  test('[A(copy)] => A[link] -> link', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    const getDropEffectA = getChangingEffects('copy', 'link');
    await render(
      <template>
        <div
          data-test="A"
          {{dropTargetForElements
            onGenerateDragPreview=(push "a:preview")
            getDropEffect=getDropEffectA
          }}
        >
          <div
            data-test="draggable"
            {{draggable onGenerateDragPreview=(push "draggable:preview")}}
          ></div>
        </div>
      </template>,
    );

    const dragStart = dragEvent('dragstart');
    byTest('draggable').dispatchEvent(dragStart);

    assert.deepEqual(ordered, ['draggable:preview', 'a:preview']);

    assert.strictEqual(dragStart.dataTransfer?.dropEffect, 'copy');

    // finish lift
    raf.step();

    const dragOver = dragEvent('dragover');
    byTest('A').dispatchEvent(dragOver);

    assert.strictEqual(dragOver.dataTransfer?.dropEffect, 'link');
  });

  test('[B(link), A(copy)] => [B(copy), A(link)] -> copy', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    const getDropEffectB = getChangingEffects('copy', 'link');
    await render(
      <template>
        <div
          {{dropTargetForElements
            onGenerateDragPreview=(push "a:preview")
            getDropEffect=(effect "move")
          }}
        >
          <div
            data-test="B"
            {{dropTargetForElements
              onGenerateDragPreview=(push "b:preview")
              getDropEffect=getDropEffectB
            }}
          >
            <div
              data-test="draggable"
              {{draggable onGenerateDragPreview=(push "draggable:preview")}}
            ></div>
          </div>
        </div>
      </template>,
    );

    const dragStart = dragEvent('dragstart');
    byTest('draggable').dispatchEvent(dragStart);

    assert.deepEqual(ordered, ['draggable:preview', 'b:preview', 'a:preview']);

    // initial 'B'
    assert.strictEqual(dragStart.dataTransfer?.dropEffect, 'copy');

    // finish lift
    raf.step();

    const dragOver = dragEvent('dragover');
    byTest('B').dispatchEvent(dragOver);

    // second 'B' drop effect
    assert.strictEqual(dragOver.dataTransfer?.dropEffect, 'link');
  });

  test('[B(default: move), A(copy)] => [B(default: move), A(link)] -> move', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    const getDropEffectA = getChangingEffects('copy', 'link');
    await render(
      <template>
        <div
          {{dropTargetForElements
            onGenerateDragPreview=(push "a:preview")
            getDropEffect=getDropEffectA
          }}
        >
          <div
            {{dropTargetForElements onGenerateDragPreview=(push "b:preview")}}
          >
            <div
              data-test="draggable"
              {{draggable onGenerateDragPreview=(push "draggable:preview")}}
            ></div>
          </div>
        </div>
      </template>,
    );
    const draggableEl = byTest('draggable');

    const event = dragEvent('dragstart');
    draggableEl.dispatchEvent(event);

    assert.deepEqual(ordered, ['draggable:preview', 'b:preview', 'a:preview']);

    assert.strictEqual(event.dataTransfer?.dropEffect, 'move');

    const dragOver = dragEvent('dragover');
    draggableEl.dispatchEvent(dragOver);

    assert.strictEqual(dragOver.dataTransfer?.dropEffect, 'move');
  });

  test('A[copy] => "dragover" -> copy', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    await render(
      <template>
        <div
          data-test="A"
          {{dropTargetForElements
            onGenerateDragPreview=(push "a:preview")
            onDragStart=(push "a:start")
            onDropTargetChange=(push "a:change")
            getDropEffect=(effect "copy")
          }}
        >
          <div
            data-test="draggable"
            {{draggable
              onGenerateDragPreview=(push "draggable:preview")
              onDragStart=(push "draggable:start")
              onDropTargetChange=(push "draggable:change")
            }}
          ></div>
        </div>
      </template>,
    );

    const dragStart = dragEvent('dragstart');
    byTest('draggable').dispatchEvent(dragStart);

    assert.strictEqual(dragStart.dataTransfer?.dropEffect, 'copy');

    assert.deepEqual(ordered, ['draggable:preview', 'a:preview']);
    ordered.length = 0;

    raf.step();

    assert.deepEqual(ordered, ['draggable:start', 'a:start']);
    ordered.length = 0;

    const dragOver = dragEvent('dragover');
    byTest('A').dispatchEvent(dragOver);

    assert.strictEqual(dragOver.dataTransfer?.dropEffect, 'copy');
    assert.deepEqual(ordered, []);
  });

  test('A[copy] => "drop" -> copy', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    await render(
      <template>
        <div
          data-test="A"
          {{dropTargetForElements
            onGenerateDragPreview=(push "a:preview")
            onDragStart=(push "a:start")
            onDropTargetChange=(push "a:change")
            onDrop=(push "a:drop")
            getDropEffect=(effect "copy")
          }}
        >
          <div
            data-test="draggable"
            {{draggable
              onGenerateDragPreview=(push "draggable:preview")
              onDragStart=(push "draggable:start")
              onDropTargetChange=(push "draggable:change")
              onDrop=(push "draggable:drop")
            }}
          ></div>
        </div>
      </template>,
    );

    const dragStart = dragEvent('dragstart');
    byTest('draggable').dispatchEvent(dragStart);

    assert.strictEqual(dragStart.dataTransfer?.dropEffect, 'copy');

    assert.deepEqual(ordered, ['draggable:preview', 'a:preview']);
    ordered.length = 0;

    raf.step();

    assert.deepEqual(ordered, ['draggable:start', 'a:start']);
    ordered.length = 0;

    // dropping on A
    const drop = dragEvent('drop');
    byTest('A').dispatchEvent(drop);

    assert.strictEqual(drop.dataTransfer?.dropEffect, 'copy');
    assert.deepEqual(ordered, ['draggable:drop', 'a:drop']);
  });
});
