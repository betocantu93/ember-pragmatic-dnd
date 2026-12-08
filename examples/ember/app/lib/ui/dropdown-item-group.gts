/**
 * `@atlaskit/dropdown-menu` DropdownItemGroup for `lib/ui/dropdown-menu.gts` menus: a `group`
 * labelled by its (optional) title. The items inside stay `menuitem`s, so the menu's keyboard
 * navigation runs across groups.
 *
 * ```gts
 * <dd.Menu>
 *   <DropdownItemGroup @title="Reorder">
 *     <dd.Item @onClick={{this.moveUp}}>Move up</dd.Item>
 *   </DropdownItemGroup>
 * </dd.Menu>
 * ```
 */
import type { TOC } from '@ember/component/template-only';
import { uniqueId } from '@ember/helper';
import './dropdown-item-group.css';

export const DropdownItemGroup: TOC<{ Args: { title?: string }; Blocks: { default: [] } }> = <template>
  {{#let (uniqueId) as |id|}}
    <div class="ex-menu-group" role="group" aria-labelledby={{if @title id}}>
      {{#if @title}}
        <span class="ex-menu-group__title" id={{id}} aria-hidden="true">{{@title}}</span>
      {{/if}}
      {{yield}}
    </div>
  {{/let}}
</template>;

export default DropdownItemGroup;
