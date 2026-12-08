// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/monitor/uniqueness.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { draggable, monitorForElements } from '#src/index.ts';
import {
  byTest,
  fireEvent,
  setupPdnd,
  testOwner,
} from '../../../../helpers/pdnd.ts';

module('upstream | element/monitor/uniqueness', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('should not treat two monitors as equal that share the same arguments', async function (assert) {
    const ordered: string[] = [];
    const push = (value: string) => () => ordered.push(value);
    const args = {
      onGenerateDragPreview: () => ordered.push('monitor:preview'),
    };
    await render(
      <template>
        <div
          data-test="A"
          {{draggable onGenerateDragPreview=(push "draggable:preview")}}
        ></div>
      </template>,
    );
    // Ember: the same args object, registered for the same owner twice.
    const owner = testOwner();
    monitorForElements(owner, args);
    monitorForElements(owner, args);

    fireEvent.dragStart(byTest('A'));

    assert.deepEqual(ordered, [
      'draggable:preview',
      'monitor:preview',
      'monitor:preview',
    ]);
  });
});
