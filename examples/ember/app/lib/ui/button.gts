/**
 * Minimal stand-ins for `@atlaskit/button` (`Button`, `IconButton`) and the few `@atlaskit/icon`
 * core glyphs the documentation examples render, styled with ADS tokens (`button.css`).
 *
 * Both buttons spread `...attributes` onto the native `<button>`, so modifiers such as a dropdown
 * menu's `{{dd.trigger}}` land on it.
 */
import type { TOC } from '@ember/component/template-only';
import { htmlSafe } from '@ember/template';
import './button.css';

type Appearance = 'default' | 'subtle' | 'primary';
type Spacing = 'default' | 'compact';

/**
 * `@atlaskit/button/new` IconButton: an icon-only button whose `label` is rendered as visually
 * hidden text (its accessible name).
 */
export const IconButton: TOC<{
  Element: HTMLButtonElement;
  Args: { label: string; appearance?: Appearance; spacing?: Spacing };
  Blocks: { default: [] };
}> = <template>
  <button
    type="button"
    class="ex-button ex-button--icon ex-button--{{if @appearance @appearance 'default'}} ex-button--{{if @spacing @spacing 'default'}}"
    ...attributes
  >
    <span class="ex-button__icon">{{yield}}</span>
    <span class="ex-visually-hidden">{{@label}}</span>
  </button>
</template>;

/** `@atlaskit/button` Button: text, with optional icon before it (the `:before` block). */
export const Button: TOC<{
  Element: HTMLButtonElement;
  Args: { appearance?: Appearance; spacing?: Spacing; type?: 'button' | 'submit' };
  Blocks: { default: []; before: [] };
}> = <template>
  <button
    type={{if @type @type "button"}}
    class="ex-button ex-button--{{if @appearance @appearance 'default'}} ex-button--{{if @spacing @spacing 'default'}}"
    ...attributes
  >
    {{#if (has-block "before")}}<span class="ex-button__icon">{{yield to="before"}}</span>{{/if}}
    {{#if (has-block)}}<span class="ex-button__label">{{yield}}</span>{{/if}}
  </button>
</template>;

/**
 * `@atlaskit/icon/core/*` glyphs (16x16). `@size="small"` draws them at 12px, `@spacing="spacious"`
 * pads them to a 24px square. With a `@label` the icon is announced (`role="img"`), otherwise it is
 * hidden from assistive technology, as upstream.
 */
const paths = {
  'show-more-horizontal':
    'M0 8a1.5 1.5 0 1 1 3 0 1.5 1.5 0 0 1-3 0m6.5 0a1.5 1.5 0 1 1 3 0 1.5 1.5 0 0 1-3 0M13 8a1.5 1.5 0 1 1 3 0 1.5 1.5 0 0 1-3 0',
  'chevron-down':
    'm14.53 6.03-6 6a.75.75 0 0 1-1.004.052l-.056-.052-6-6 1.06-1.06L8 10.44l5.47-5.47z',
  'chevron-right':
    'm6.03 1.47 6 6a.75.75 0 0 1 .052 1.004l-.052.056-6 6-1.06-1.06L10.44 8 4.97 2.53z',
  cross:
    'M13.53 3.53 9.06 8l4.47 4.47-1.06 1.06L8 9.06l-4.47 4.47-1.06-1.06L6.94 8 2.47 3.53l1.06-1.06L8 6.94l4.47-4.47z',
} as const;

export type IconName = keyof typeof paths;

const pathFor = (name: IconName) => paths[name];
const px = (size?: 'small' | 'medium') => (size === 'small' ? '12' : '16');

export const Icon: TOC<{
  Args: {
    name: IconName;
    label?: string;
    size?: 'small' | 'medium';
    spacing?: 'none' | 'spacious';
    color?: string;
  };
}> = <template>
  <span
    class="ex-icon {{if (isSpacious @spacing) 'ex-icon--spacious'}}"
    role={{if @label "img"}}
    aria-label={{if @label @label}}
    aria-hidden={{if @label undefined "true"}}
    style={{if @color (iconColor @color)}}
  ><svg width={{px @size}} height={{px @size}} fill="none" viewBox="0 0 16 16" role="presentation"><path
        fill="currentcolor"
        fill-rule="evenodd"
        clip-rule="evenodd"
        d={{pathFor @name}}
      /></svg></span>
</template>;

function isSpacious(spacing?: string) {
  return spacing === 'spacious';
}

function iconColor(color: string) {
  return htmlSafe(`color: ${color}`);
}
