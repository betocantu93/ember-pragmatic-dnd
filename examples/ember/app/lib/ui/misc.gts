/**
 * Minimal stand-ins for the Atlaskit components upstream's examples render next to the drag and
 * drop bits (`@atlaskit/badge`, `@atlaskit/avatar`, `@atlaskit/lozenge`), styled with ADS tokens.
 */
import type { TOC } from '@ember/component/template-only';

export const Badge: TOC<{ Blocks: { default: [] } }> = <template>
  <span class="ex-badge">{{yield}}</span>
</template>;

export const Avatar: TOC<{ Args: { src?: string; size?: 'small' | 'medium' | 'large'; name?: string } }> =
  <template>
    <span class="ex-avatar ex-avatar--{{if @size @size 'medium'}}" role={{if @name "img"}} aria-label={{@name}}>
      {{#if @src}}
        <img src={{@src}} alt="" />
      {{else}}
        <svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="9" r="4.5" fill="currentColor" /><path d="M3.5 21a8.5 8.5 0 0 1 17 0z" fill="currentColor" /></svg>
      {{/if}}
    </span>
  </template>;

export const Lozenge: TOC<{ Args: { appearance?: string }; Blocks: { default: [] } }> = <template>
  <span class="ex-lozenge ex-lozenge--{{if @appearance @appearance 'default'}}">{{yield}}</span>
</template>;
