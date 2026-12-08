// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/draggable/drag-handle-guardrails.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { draggable } from '#src/index.ts';
import {
  appendToBody,
  setElementFromPoint,
  setupPdnd,
  spy,
  spyOn,
} from '../../../../helpers/pdnd.ts';

module('upstream | element/draggable/drag-handle-guardrails', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('should warn if a drag handle is parent of the draggable', async function (assert) {
    const warn = spyOn(console, 'warn', () => {});
    // Ember: the drag handle is a plain (non-registered) element, created imperatively; the
    // draggable is rendered into it with `{{#in-element}}` so the handle is its parent.
    const dragHandleThatIsTheParent = document.createElement('div');
    const onGenerateDragPreview = spy();
    const cleanups = [
      appendToBody(dragHandleThatIsTheParent),
      setElementFromPoint(dragHandleThatIsTheParent),
    ];
    try {
      await render(
        <template>
          {{#in-element dragHandleThatIsTheParent}}
            {{! ❌ this is bad, the drag handle cannot be a parent of the draggable }}
            <div
              {{draggable
                dragHandle=dragHandleThatIsTheParent
                onGenerateDragPreview=onGenerateDragPreview
              }}
            ></div>
          {{/in-element}}
        </template>,
      );

      assert.true(warn.spy.called);
    } finally {
      warn.restore();
      cleanups.forEach((fn) => fn());
    }
  });

  test('should warn if a drag handle is disconnected from the draggable', async function (assert) {
    const warn = spyOn(console, 'warn', () => {});
    // No parent/child relationship between dragHandle and element
    const dragHandle = document.createElement('div');
    const onGenerateDragPreview = spy();
    const cleanups = [
      appendToBody(dragHandle),
      setElementFromPoint(dragHandle),
    ];
    try {
      await render(
        <template>
          <div
            {{draggable
              dragHandle=dragHandle
              onGenerateDragPreview=onGenerateDragPreview
            }}
          ></div>
        </template>,
      );

      assert.true(warn.spy.called);
    } finally {
      warn.restore();
      cleanups.forEach((fn) => fn());
    }
  });
});
