/**
 * Minimal stand-ins for `@atlaskit/menu` (`MenuGroup`, `Section`, `ButtonItem`), styled with ADS
 * tokens (`menu-group.css`).
 *
 * ```gts
 * <MenuGroup>
 *   <MenuSection @title="Starred">
 *     <ButtonItem @description="Next-gen software project">
 *       <:iconBefore><img src="..." alt="" /></:iconBefore>
 *       <:default>Navigation System</:default>
 *     </ButtonItem>
 *   </MenuSection>
 *   <MenuSection @hasSeparator={{true}}>
 *     <ButtonItem>View all projects</ButtonItem>
 *   </MenuSection>
 * </MenuGroup>
 * ```
 */
import type { TOC } from '@ember/component/template-only';
import './menu-group.css';

export const MenuGroup: TOC<{ Element: HTMLDivElement; Blocks: { default: [] } }> = <template>
  <div class="ex-mg-group" role="group" ...attributes>{{yield}}</div>
</template>;

export const MenuSection: TOC<{
  Element: HTMLDivElement;
  Args: { title?: string; hasSeparator?: boolean };
  Blocks: { default: [] };
}> = <template>
  <div
    class="ex-mg-section {{if @hasSeparator 'ex-mg-section--separator'}}"
    role="group"
    aria-label={{@title}}
    ...attributes
  >
    {{#if @title}}<div class="ex-mg-section__title" aria-hidden="true">{{@title}}</div>{{/if}}
    {{yield}}
  </div>
</template>;

export const ButtonItem: TOC<{
  Element: HTMLButtonElement;
  Args: { description?: string };
  Blocks: { default: []; iconBefore: [] };
}> = <template>
  <button type="button" class="ex-mg-item" ...attributes>
    {{#if (has-block "iconBefore")}}<span class="ex-mg-item__before">{{yield to="iconBefore"}}</span>{{/if}}
    <span class="ex-mg-item__content">
      <span class="ex-mg-item__title">{{yield}}</span>
      {{#if @description}}<span class="ex-mg-item__description">{{@description}}</span>{{/if}}
    </span>
  </button>
</template>;
