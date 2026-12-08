// Ported from @atlaskit/pragmatic-drag-and-drop-react-drop-indicator
// __tests__/unit/colors.test.tsx
//
// Ember: `rerender(<X ... />)` is changing tracked state the template reads, then `settled()`.
// Token values come from our `token()` (`var(--ds-*, <fallback>)`) instead of `@atlaskit/tokens`.
// Upstream's group styles are Compiled classes (`expectTokenStyle` looks the class rules up in the
// stylesheets); ours are inline styles, so the check reads `style.getPropertyValue()` on the
// group's `<div>`, and "no classes while inactive" becomes "no `style` attribute while inactive".
// Upstream's forwarded `ref` is a `{{ref}}` modifier on the component (it lands on the `<div>`).
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import {
  render,
  settled,
  type RenderingTestContext,
} from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import type { TOC } from '@ember/component/template-only';
import type { Instruction as TreeInstruction } from '@atlaskit/pragmatic-drag-and-drop-hitbox/tree-item';
import type { Instruction as ListInstruction } from '@atlaskit/pragmatic-drag-and-drop-hitbox/list-item';
import { token } from '#src/drop-indicator/internal/tokens.ts';
import { DropIndicator as Border } from '#src/drop-indicator/border.gts';
import { DropIndicator as Box } from '#src/drop-indicator/box.gts';
import { GroupDropIndicator } from '#src/drop-indicator/group.gts';
import { DropIndicator as ListItem } from '#src/drop-indicator/list-item.gts';
import { DropIndicator as TreeItem } from '#src/drop-indicator/tree-item.gts';
import type { Colors } from '#src/drop-indicator/types.ts';
import { Ref, ref } from '../../helpers/pdnd.ts';

// Ember: upstream reads the first <div>; older Ember wraps rendering tests in a <div>, so the
// indicator is found by its data attribute instead.
function stroke(container: ParentNode): string {
  return (
    container.querySelector('[data-drop-indicator]') as HTMLElement
  ).style.getPropertyValue('--stroke-color');
}

// Assert token roles: the inline style declares the token (see the header comment).
function expectTokenStyle(
  assert: Assert,
  element: HTMLElement,
  property: string,
  tokenValue: string,
): void {
  assert.strictEqual(
    element.style.getPropertyValue(property),
    tokenValue,
    `${property} token`,
  );
}

class State<T> {
  @tracked value: T;
  constructor(value: T) {
    this.value = value;
  }
}

const colorsCases = [undefined, 'standard', 'dedicated'] as const;

colorsCases.forEach((colors: Colors | undefined) => {
  module(
    `upstream | react-drop-indicator/colors > colors=${colors}`,
    function (hooks) {
      setupRenderingTest(hooks);

      const defaultColor =
        colors === 'dedicated'
          ? token('color.border.dropindicator')
          : token('color.border.selected');
      const warningColor =
        colors === 'dedicated'
          ? token('color.border.dropindicator.warning')
          : token('color.border.warning');

      const indicators: ReadonlyArray<readonly [string, TOC<object>, string]> =
        [
          [
            'box',
            <template><Box @edge="top" @colors={{colors}} /></template>,
            defaultColor,
          ],
          [
            'warning box',
            <template>
              <Box @edge="top" @appearance="warning" @colors={{colors}} />
            </template>,
            warningColor,
          ],
          [
            'border',
            <template><Border @colors={{colors}} /></template>,
            defaultColor,
          ],
          [
            'warning border',
            <template>
              <Border @appearance="warning" @colors={{colors}} />
            </template>,
            warningColor,
          ],
        ];
      indicators.forEach(([name, indicator, expected]) => {
        test(`uses the expected stroke for ${name}`, async function (this: RenderingTestContext, assert) {
          await render(indicator);
          assert.strictEqual(stroke(this.element), expected);
        });
      });

      (['vertical', 'horizontal'] as const).forEach((axis) => {
        module(`list axis=${axis}`, function () {
          (['reorder-before', 'reorder-after', 'combine'] as const).forEach(
            (operation) => {
              test(`preserves blocked feedback for ${operation}`, async function (this: RenderingTestContext, assert) {
                const instruction = new State<ListInstruction>({
                  operation,
                  axis,
                  blocked: false,
                });
                await render(
                  <template>
                    <ListItem
                      @colors={{colors}}
                      @instruction={{instruction.value}}
                    />
                  </template>,
                );
                assert.strictEqual(stroke(this.element), defaultColor);
                instruction.value = { operation, axis, blocked: true };
                await settled();
                assert.strictEqual(stroke(this.element), warningColor);
              });
            },
          );
        });
      });

      (
        [
          { type: 'reorder-above', currentLevel: 1, indentPerLevel: 16 },
          { type: 'reorder-below', currentLevel: 1, indentPerLevel: 16 },
          { type: 'make-child', currentLevel: 1, indentPerLevel: 16 },
          {
            type: 'reparent',
            currentLevel: 2,
            desiredLevel: 1,
            indentPerLevel: 16,
          },
        ] as Exclude<TreeInstruction, { type: 'instruction-blocked' }>[]
      ).forEach((instruction) => {
        test(`preserves blocked feedback for ${instruction.type}`, async function (this: RenderingTestContext, assert) {
          const state = new State<TreeInstruction>(instruction);
          await render(
            <template>
              <TreeItem @colors={{colors}} @instruction={{state.value}} />
            </template>,
          );
          assert.strictEqual(stroke(this.element), defaultColor);
          state.value = { type: 'instruction-blocked', desired: instruction };
          await settled();
          assert.strictEqual(stroke(this.element), warningColor);
        });
      });

      test('applies group colors only while active and preserves the forwarded ref', async function (this: RenderingTestContext, assert) {
        const groupRef = new Ref<HTMLDivElement>();
        const isActive = new State(true);
        await render(
          <template>
            <GroupDropIndicator
              @colors={{colors}}
              @isActive={{isActive.value}}
              @testId="group"
              {{ref groupRef}}
            >
              Content
            </GroupDropIndicator>
          </template>,
        );
        const group = document.querySelector(
          '[data-testid="group"]',
        ) as HTMLDivElement;
        assert.strictEqual(groupRef.current, group);
        expectTokenStyle(assert, group, 'outline-color', defaultColor);
        expectTokenStyle(
          assert,
          group,
          'background-color',
          colors === 'dedicated'
            ? token('color.background.droptarget')
            : token('color.background.information'),
        );
        isActive.value = false;
        await settled();
        assert.dom(group).doesNotHaveAttribute('style');
        assert.strictEqual(groupRef.current, group);
      });
    },
  );
});

module('upstream | react-drop-indicator/colors', function (hooks) {
  setupRenderingTest(hooks);

  test('can switch color schemes without changing box geometry', async function (this: RenderingTestContext, assert) {
    const colors = new State<Colors | undefined>(undefined);
    await render(
      <template>
        <Box
          @edge="left"
          @gap="8px"
          @indent="16px"
          @type="terminal-no-bleed"
          @colors={{colors.value}}
        />
      </template>,
    );
    const indicator = this.element.querySelector(
      '[data-drop-indicator]',
    ) as HTMLElement;
    const classes = indicator.className;
    const geometry = Array.from(indicator.style)
      .filter((name) => name !== '--stroke-color')
      .map((name) => [name, indicator.style.getPropertyValue(name)] as const);

    colors.value = 'dedicated';
    await settled();
    assert.strictEqual(
      this.element.querySelector('[data-drop-indicator]'),
      indicator,
    );
    assert.strictEqual(
      stroke(this.element),
      token('color.border.dropindicator'),
    );
    assert.strictEqual(indicator.className, classes);
    for (const [name, value] of geometry) {
      assert.strictEqual(indicator.style.getPropertyValue(name), value, name);
    }

    colors.value = undefined;
    await settled();
    assert.strictEqual(stroke(this.element), token('color.border.selected'));
  });

  test('can render both schemes together', async function (this: RenderingTestContext, assert) {
    await render(
      <template>
        <Box @edge="top" />
        <Box @edge="bottom" @colors="dedicated" />
      </template>,
    );
    // Ember: the line's terminal is a child `<span>`, not a `<div>`, so `div`s are the lines
    const [standard, dedicated] = Array.from(
      this.element.querySelectorAll<HTMLElement>('[data-drop-indicator]'),
    );
    assert.strictEqual(
      standard!.style.getPropertyValue('--stroke-color'),
      token('color.border.selected'),
    );
    assert.strictEqual(
      dedicated!.style.getPropertyValue('--stroke-color'),
      token('color.border.dropindicator'),
    );
  });

  test('can switch group colors while active', async function (this: RenderingTestContext, assert) {
    const colors = new State<Colors | undefined>(undefined);
    await render(
      <template>
        <GroupDropIndicator
          @isActive={{true}}
          @colors={{colors.value}}
          @testId="group"
        >
          Content
        </GroupDropIndicator>
      </template>,
    );
    const group = document.querySelector(
      '[data-testid="group"]',
    ) as HTMLDivElement;
    colors.value = 'dedicated';
    await settled();
    assert.strictEqual(document.querySelector('[data-testid="group"]'), group);
    expectTokenStyle(
      assert,
      group,
      'outline-color',
      token('color.border.dropindicator'),
    );
    expectTokenStyle(
      assert,
      group,
      'background-color',
      token('color.background.droptarget'),
    );
  });
});
