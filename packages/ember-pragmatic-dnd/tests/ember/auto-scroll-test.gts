// Smoke test for `{{autoScrollForElements}}`: upstream's `autoScrollForElements()` marks the
// element with `data-auto-scrollable="true"` (auto-scroll `over-element/data-attributes`) and
// removes it on cleanup.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { draggable } from '#src/index.ts';
import { autoScrollForElements } from '#src/auto-scroll/element.ts';
import { byTest, setupPdnd } from '../helpers/pdnd.ts';

module('ember | auto-scroll', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  test('{{autoScrollForElements}} registers, and cleans up when removed', async function (assert) {
    class Shown {
      @tracked value = true;
    }
    const shown = new Shown();
    await render(
      <template>
        {{#if shown.value}}
          <div data-test="scrollable" {{autoScrollForElements}}>
            <div {{draggable}}></div>
          </div>
        {{/if}}
      </template>,
    );
    const element = byTest('scrollable');

    assert.dom(element).hasAttribute('data-auto-scrollable', 'true');

    shown.value = false;
    await settled();

    assert.dom(element).doesNotHaveAttribute('data-auto-scrollable');
  });
});
