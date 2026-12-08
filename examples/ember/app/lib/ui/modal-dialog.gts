/**
 * A stand-in for `@atlaskit/modal-dialog` (Modal, ModalHeader + ModalTitle, ModalBody, ModalFooter)
 * built on the native `<dialog>`: `showModal()` gives the blanket (`::backdrop`), the focus trap,
 * the top layer and returning focus to the previously focused element on close, as ADS's modal.
 *
 * Render it only while open (as upstream renders `<Modal>` inside `<ModalTransition>`):
 *
 * ```gts
 * {{#if this.isOpen}}
 *   <ModalDialog @title="Move" @onClose={{this.close}} as |m|>
 *     <m.Body>...</m.Body>
 *     <m.Footer>...</m.Footer>
 *   </ModalDialog>
 * {{/if}}
 * ```
 *
 * Escape, the header's close button and a click on the blanket call `@onClose`. The element with
 * `autofocus` inside it gets focus on open (upstream's `autoFocus` ref), else the first focusable.
 */
import type { TOC } from '@ember/component/template-only';
import { hash, uniqueId } from '@ember/helper';
import { on } from '@ember/modifier';
import { modifier } from 'ember-modifier';
import { IconButton, Icon } from './button.gts';
import './modal-dialog.css';

// ModalHeader with ModalTitle and `hasCloseButton`
const Header: TOC<{ Args: { id: string; title: string; onClose: () => void } }> = <template>
  <div class="ex-modal__header">
    <h1 class="ex-modal__title" id={{@id}}>{{@title}}</h1>
    <IconButton @label="Close Modal" @appearance="subtle" {{on "click" @onClose}}>
      <Icon @name="cross" />
    </IconButton>
  </div>
</template>;

const Body: TOC<{ Blocks: { default: [] } }> = <template>
  <div class="ex-modal__body">{{yield}}</div>
</template>;

const Footer: TOC<{ Blocks: { default: [] } }> = <template>
  <div class="ex-modal__footer">{{yield}}</div>
</template>;

const showModal = modifier((dialog: HTMLDialogElement, [onClose]: [() => void]) => {
  dialog.showModal();
  const onCancel = (event: Event) => {
    // Ember removes the dialog: let `@onClose` decide.
    event.preventDefault();
    onClose();
  };
  const onClick = (event: MouseEvent) => {
    // A click on the dialog element itself is a click on the blanket around the content box.
    if (event.target === dialog) onClose();
  };
  dialog.addEventListener('cancel', onCancel);
  dialog.addEventListener('click', onClick);
  return () => {
    dialog.removeEventListener('cancel', onCancel);
    dialog.removeEventListener('click', onClick);
    if (dialog.open) dialog.close();
  };
});

export interface ModalDialogSignature {
  Element: HTMLDivElement;
  Args: {
    title: string;
    onClose: () => void;
    width?: 'small' | 'medium' | 'large';
    /** Wrap the content in a `<form>` with this submit handler (upstream's `<Form>` inside `<Modal>`). */
    onSubmit?: (event: SubmitEvent) => void;
  };
  Blocks: {
    default: [{ Body: typeof Body; Footer: typeof Footer }];
  };
}

const preventAndCall = (fn?: (event: SubmitEvent) => void) => (event: SubmitEvent) => {
  event.preventDefault();
  fn?.(event);
};

export const ModalDialog: TOC<ModalDialogSignature> = <template>
  {{#let (uniqueId) as |titleId|}}
    <dialog
      class="ex-modal ex-modal--{{if @width @width 'medium'}}"
      aria-labelledby={{titleId}}
      aria-modal="true"
      {{showModal @onClose}}
    >
      <div class="ex-modal__content" ...attributes>
        {{#if @onSubmit}}
          <form class="ex-modal__form" {{on "submit" (preventAndCall @onSubmit)}}>
            <Header @id={{titleId}} @title={{@title}} @onClose={{@onClose}} />
            {{yield (hash Body=Body Footer=Footer)}}
          </form>
        {{else}}
          <Header @id={{titleId}} @title={{@title}} @onClose={{@onClose}} />
          {{yield (hash Body=Body Footer=Footer)}}
        {{/if}}
      </div>
    </dialog>
  {{/let}}
</template>;

export default ModalDialog;
