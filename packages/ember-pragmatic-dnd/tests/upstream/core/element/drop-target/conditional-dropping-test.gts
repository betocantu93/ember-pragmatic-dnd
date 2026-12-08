// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/drop-target/conditional-dropping.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
} from '#src/index.ts';
import {
  byTest,
  fireEvent,
  raf,
  setupPdnd,
  testOwner,
  userEvent,
} from '../../../../helpers/pdnd.ts';

const yes = () => true;
const no = () => false;

module('upstream | element/drop-target/conditional-dropping', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('scenario: [A(blocked)] = [] (blocked drop targets are ignored when lifting)', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);

    monitorForElements(testOwner(), {
      onDragStart: () => ordered.push('monitor:start'),
    });
    await render(
      <template>
        <div {{dropTargetForElements canDrop=no onDragStart=(push "a:start")}}>
          <div
            data-test="draggable"
            {{draggable onDragStart=(push "draggable:start")}}
          ></div>
        </div>
      </template>,
    );

    userEvent.lift(byTest('draggable'));

    assert.deepEqual(ordered, ['draggable:start', 'monitor:start']);
  });

  const triggers = [
    {
      name: 'dragenter',
      fire: (element: Element) => fireEvent.dragEnter(element),
    },
    {
      name: 'dragover',
      fire: (element: Element) => fireEvent.dragOver(element),
    },
  ];

  triggers.forEach((trigger) => {
    module(`update trigger: ${trigger.name}`, function () {
      test('scenario: [] -> [A(blocked)] = [] (blocked drop targets are ignored when entering)', async function (assert) {
        const ordered: string[] = [];
        const push = (value: string) => () => ordered.push(value);

        monitorForElements(testOwner(), {
          onDragStart: () => ordered.push('monitor:start'),
          onDropTargetChange: () => ordered.push('monitor:update'),
        });
        await render(
          <template>
            <div
              {{dropTargetForElements
                canDrop=no
                onDragStart=(push "a:start")
                onDragEnter=(push "a:enter")
                onDragLeave=(push "a:leave")
                onDropTargetChange=(push "a:update")
              }}
            ></div>
            <div
              data-test="draggable"
              {{draggable
                onDragStart=(push "draggable:start")
                onDropTargetChange=(push "draggable:update")
              }}
            ></div>
          </template>,
        );
        const draggableEl = byTest('draggable');

        userEvent.lift(draggableEl);

        assert.deepEqual(ordered, ['draggable:start', 'monitor:start']);
        ordered.length = 0;

        trigger.fire(draggableEl);

        assert.deepEqual(ordered, []);
      });

      test('scenario: [A] -> [A(blocked)] = [] (drop targets can change their mind about being blocked)', async function (assert) {
        const ordered: string[] = [];
        const push = (value: string) => () => ordered.push(value);

        let allowDropInA: boolean = true;
        const canDrop = () => allowDropInA;

        monitorForElements(testOwner(), {
          onDragStart: () => ordered.push('monitor:start'),
          onDropTargetChange: () => ordered.push('monitor:update'),
        });
        await render(
          <template>
            <div
              {{dropTargetForElements
                canDrop=canDrop
                onDragStart=(push "a:start")
                onDragEnter=(push "a:enter")
                onDragLeave=(push "a:leave")
                onDropTargetChange=(push "a:update")
              }}
            >
              <div
                data-test="draggable"
                {{draggable
                  onDragStart=(push "draggable:start")
                  onDropTargetChange=(push "draggable:update")
                }}
              ></div>
            </div>
          </template>,
        );
        const draggableEl = byTest('draggable');

        userEvent.lift(draggableEl);

        assert.deepEqual(ordered, [
          'draggable:start',
          'a:start',
          'monitor:start',
        ]);
        ordered.length = 0;

        // now disabling A
        allowDropInA = false;

        trigger.fire(draggableEl);

        assert.deepEqual(ordered, [
          'draggable:update',
          'a:update',
          // leaving A
          'a:leave',
          'monitor:update',
        ]);
      });

      test('scenario: [] -> [C, B(blocked), A] = [C, A] (blocking continues upward search)', async function (assert) {
        const ordered: string[] = [];
        const push = (value: string) => () => ordered.push(value);

        await render(
          <template>
            <div
              data-test="draggable"
              {{draggable onDropTargetChange=(push "draggable:update")}}
            ></div>
            {{! I will allow a drop (but it won't matter because B will block it) }}
            <div
              {{dropTargetForElements
                canDrop=yes
                onDropTargetChange=(push "a:update")
                onDragEnter=(push "a:enter")
                onDragLeave=(push "a:leave")
              }}
            >
              {{! I am not going to allow a drop }}
              <div
                {{dropTargetForElements
                  canDrop=no
                  onDropTargetChange=(push "b:update")
                  onDragEnter=(push "b:enter")
                  onDragLeave=(push "b:leave")
                }}
              >
                <div
                  data-test="C"
                  {{dropTargetForElements
                    canDrop=yes
                    onDropTargetChange=(push "c:update")
                    onDragEnter=(push "c:enter")
                    onDragLeave=(push "c:leave")
                  }}
                ></div>
              </div>
            </div>
          </template>,
        );

        fireEvent.dragStart(byTest('draggable'));

        raf.step();

        fireEvent.dragEnter(byTest('C'));

        assert.deepEqual(ordered, [
          'draggable:update',
          'c:update',
          'c:enter',
          'a:update',
          'a:enter',
        ]);
      });

      test('scenario: [] -> [C, B(blocked), A] = [C, A] (blocked drop targets should not have data/dropEffect requested)', async function (assert) {
        const ordered: string[] = [];
        const data = (name: string) => () => {
          ordered.push(`${name}:data`);
          return {};
        };
        const dropEffect = (name: string) => () => {
          ordered.push(`${name}:dropEffect`);
          return 'move' as const;
        };

        await render(
          <template>
            <div data-test="draggable" {{draggable}}></div>
            {{! I will allow a drop (but it won't matter because B will block it) }}
            <div
              {{dropTargetForElements
                canDrop=yes
                getData=(data "a")
                getDropEffect=(dropEffect "a")
              }}
            >
              {{! I am not going to allow a drop }}
              <div
                {{dropTargetForElements
                  canDrop=no
                  getData=(data "b")
                  getDropEffect=(dropEffect "b")
                }}
              >
                {{! canDrop: () => true is the default }}
                <div
                  data-test="C"
                  {{dropTargetForElements
                    getData=(data "c")
                    getDropEffect=(dropEffect "c")
                  }}
                ></div>
              </div>
            </div>
          </template>,
        );

        fireEvent.dragStart(byTest('draggable'));
        raf.step();
        assert.deepEqual(ordered, []);

        fireEvent.dragEnter(byTest('C'));

        assert.deepEqual(ordered, [
          'c:data',
          'c:dropEffect',
          'a:data',
          'a:dropEffect',
        ]);
      });
    });
  });
});
