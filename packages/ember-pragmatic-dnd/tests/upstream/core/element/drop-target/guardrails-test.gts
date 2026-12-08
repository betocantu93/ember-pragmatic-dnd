// Ported from @atlaskit/pragmatic-drag-and-drop
// __tests__/unit/element/drop-target/guardrails.spec.ts
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { dropTargetForElements } from '#src/index.ts';
import { dropTargetForExternal } from '#src/adapter/drop-target-for-external.ts';
import { reset, setupPdnd, spyOn } from '../../../../helpers/pdnd.ts';

class Second {
  @tracked registered = false;
}

module('upstream | element/drop-target/guardrails', function (hooks) {
  setupRenderingTest(hooks);
  setupPdnd(hooks);

  let warn: ReturnType<typeof spyOn>;
  hooks.beforeEach(() => {
    warn = spyOn(console, 'warn', () => {});
    reset();
  });
  hooks.afterEach(() => warn.restore());

  // Ember: the second registration is a conditional modifier on the same element, added by
  // re-rendering, so the warning can be checked between the two registrations.
  test('should warn if registering two drop targets of the same type on an element', async function (assert) {
    const second = new Second();

    await render(
      <template>
        <div
          {{dropTargetForElements}}
          {{(if second.registered (modifier dropTargetForElements))}}
        ></div>
      </template>,
    );

    assert.false(warn.spy.called);

    second.registered = true;
    await settled();

    assert.true(warn.spy.called);
  });

  test('should not warn if registering two drop targets of different types on an element', async function (assert) {
    const second = new Second();

    await render(
      <template>
        <div
          {{dropTargetForElements}}
          {{(if second.registered (modifier dropTargetForExternal))}}
        ></div>
      </template>,
    );

    assert.false(warn.spy.called);

    second.registered = true;
    await settled();

    assert.false(warn.spy.called);
  });

  // this can mess with detecting when entering / leaving an iframe
  test('should warn if registering an iframe element as a drop target', async function (assert) {
    await render(
      <template>
        <iframe title="frame" {{dropTargetForElements}}></iframe>
      </template>,
    );

    assert.true(warn.spy.called);
  });
});
