/**
 * A small accessible dropdown menu standing in for `@atlaskit/dropdown-menu` in the example ports
 * (upstream renders it with `shouldRenderToParent`, so the menu sits next to its trigger).
 *
 * ```gts
 * <DropdownMenu as |dd|>
 *   <DragHandleButton @label="Reorder" {{dd.trigger}} />
 *   <dd.Menu>
 *     <dd.Item @onClick={{this.moveUp}} @isDisabled={{this.isFirst}}>Move up</dd.Item>
 *   </dd.Menu>
 * </DropdownMenu>
 * ```
 *
 * Behavior follows the ADS menu: the trigger gets `aria-haspopup`/`aria-expanded`; opening from the
 * keyboard focuses the first enabled item; ArrowUp/ArrowDown/Home/End move focus; Escape, a click
 * outside or choosing an item closes it and returns focus to the trigger (after the re-render, as
 * the item may have moved the trigger in the DOM).
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { schedule } from '@ember/runloop';
import { modifier } from 'ember-modifier';
import type { TOC } from '@ember/component/template-only';
import type { WithBoundArgs } from '@glint/template';

let nextId = 0;

class Menu extends Component<{
  Args: { dd: DropdownMenu };
  Blocks: { default: [] };
}> {
  <template>
    {{#if @dd.isOpen}}
      <div
        class="ex-menu"
        role="menu"
        id={{@dd.menuId}}
        {{@dd.registerMenu}}
        {{on "keydown" @dd.onMenuKeydown}}
      >
        {{yield}}
      </div>
    {{/if}}
  </template>
}

const Item: TOC<{
  Args: { dd: DropdownMenu; onClick?: () => void; isDisabled?: boolean };
  Blocks: { default: [] };
}> = <template>
  <button
    type="button"
    class="ex-menu__item"
    role="menuitem"
    tabindex="-1"
    aria-disabled={{if @isDisabled "true"}}
    {{on "click" (@dd.choose @onClick @isDisabled)}}
  >{{yield}}</button>
</template>;

export interface DropdownMenuSignature {
  Blocks: {
    default: [
      {
        trigger: DropdownMenu['trigger'];
        Menu: WithBoundArgs<typeof Menu, 'dd'>;
        Item: WithBoundArgs<typeof Item, 'dd'>;
        isOpen: boolean;
      },
    ];
  };
}

export default class DropdownMenu extends Component<DropdownMenuSignature> {
  @tracked isOpen = false;
  menuId = `ex-menu-${++nextId}`;
  triggerEl: HTMLElement | null = null;
  menuEl: HTMLElement | null = null;
  focusFirstOnOpen = false;

  trigger = modifier((element: HTMLElement) => {
    this.triggerEl = element;
    element.setAttribute('aria-haspopup', 'true');
    element.setAttribute('aria-controls', this.menuId);
    const sync = () => element.setAttribute('aria-expanded', String(this.isOpen));
    sync();
    const onClick = (event: MouseEvent) => {
      // `detail === 0`: activated from the keyboard (Enter/Space on the button)
      this.toggle(event.detail === 0);
      sync();
    };
    const onKeydown = (event: KeyboardEvent) => {
      // A menu opened with the mouse leaves focus on the trigger: Escape still closes it.
      if (event.key === 'Escape' && this.isOpen) {
        event.preventDefault();
        this.close(true);
        return;
      }
      if (event.key === 'ArrowDown' && !this.isOpen) {
        event.preventDefault();
        this.toggle(true);
        sync();
      }
    };
    element.addEventListener('click', onClick);
    element.addEventListener('keydown', onKeydown);
    this.syncTrigger = sync;
    return () => {
      element.removeEventListener('click', onClick);
      element.removeEventListener('keydown', onKeydown);
      if (this.triggerEl === element) this.triggerEl = null;
    };
  });

  syncTrigger = () => {};

  registerMenu = modifier((element: HTMLElement) => {
    this.menuEl = element;
    if (this.focusFirstOnOpen) this.items()[0]?.focus();
    const onPointerDown = (event: PointerEvent) => {
      const target = event.target as Node;
      if (element.contains(target) || this.triggerEl?.contains(target)) return;
      this.close(false);
    };
    document.addEventListener('pointerdown', onPointerDown, true);
    return () => {
      document.removeEventListener('pointerdown', onPointerDown, true);
      this.menuEl = null;
    };
  });

  items(): HTMLElement[] {
    return Array.from(
      this.menuEl?.querySelectorAll<HTMLElement>('[role="menuitem"]:not([aria-disabled="true"])') ??
        [],
    );
  }

  toggle(fromKeyboard: boolean): void {
    if (this.isOpen) {
      this.close(true);
      return;
    }
    this.focusFirstOnOpen = fromKeyboard;
    this.isOpen = true;
  }

  close(returnFocus: boolean): void {
    this.isOpen = false;
    this.syncTrigger();
    if (!returnFocus) return;
    // The chosen item may have re-ordered the list (and moved the trigger): focus after render.
    schedule('afterRender', () => this.triggerEl?.focus());
  }

  onMenuKeydown = (event: KeyboardEvent) => {
    const items = this.items();
    const index = items.indexOf(document.activeElement as HTMLElement);
    const focus = (i: number) => items[(i + items.length) % items.length]?.focus();
    switch (event.key) {
      case 'Escape':
        event.preventDefault();
        this.close(true);
        break;
      case 'ArrowDown':
        event.preventDefault();
        focus(index + 1);
        break;
      case 'ArrowUp':
        event.preventDefault();
        focus(index - 1);
        break;
      case 'Home':
        event.preventDefault();
        focus(0);
        break;
      case 'End':
        event.preventDefault();
        focus(items.length - 1);
        break;
      case 'Tab':
        this.close(false);
        break;
    }
  };

  choose = (onClick?: () => void, isDisabled?: boolean) => () => {
    if (isDisabled) return;
    onClick?.();
    this.close(true);
  };

  <template>
    <span class="ex-menu-anchor">{{yield
      (hash
        trigger=this.trigger
        Menu=(component Menu dd=this)
        Item=(component Item dd=this)
        isOpen=this.isOpen
      )
    }}</span>
  </template>
}
