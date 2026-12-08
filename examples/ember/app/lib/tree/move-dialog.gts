/**
 * Port of `documentation/examples/pieces/tree/move-dialog.tsx` (identical to
 * `pieces/tree-legacy/move-dialog.tsx`): the accessible alternative to dragging a tree item. Pick
 * a new parent and a position in it.
 *
 * `@atlaskit/modal-dialog` + `@atlaskit/form` + `@atlaskit/select` become `lib/ui/modal-dialog.gts`
 * with labelled native `<select>`s.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { uniqueId } from '@ember/helper';
import { ModalDialog } from '#app/lib/ui/modal-dialog.gts';
import { Button } from '#app/lib/ui/button.gts';

type MoveTarget = { id: string };

/** What the dialog needs from the tree (a subset of the tree's context). */
export interface MoveDialogTreeContext {
  dispatch: (action: { type: 'modal-move'; itemId: string; targetId: string; index: number }) => void;
  getChildrenOfItem: (itemId: string) => MoveTarget[];
  getMoveTargets: (args: { itemId: string }) => MoveTarget[];
  getPathToItem: (itemId: string) => string[];
}

type Option<T> = { label: string; value: T };

export class MoveDialog extends Component<{
  Args: { onClose: () => void; itemId: string; tree: MoveDialogTreeContext };
}> {
  // Computed once, when the dialog opens (upstream memoizes them on the item id)
  options: Option<string>[] = (() => {
    const targets = this.args.tree.getMoveTargets({ itemId: this.args.itemId });
    const targetOptions = targets.map((item) => ({ label: `Item ${item.id}`, value: item.id }));
    return [{ label: 'No parent', value: '' }, ...targetOptions];
  })();

  defaultParent: Option<string> = (() => {
    const path = this.args.tree.getPathToItem(this.args.itemId);
    const parentId = path[path.length - 1] ?? '';
    const option = this.options.find((option) => option.value === parentId);
    if (!option) throw new Error('Invariant failed: no option for the current parent');
    return option;
  })();

  @tracked parentId: string = this.defaultParent.value;
  /**
   * Whenever the options change we are resetting the value to the first value.
   *
   * This is to prevent an out of bounds selection.
   */
  @tracked position = 1;

  get positionOptions(): Option<number>[] {
    const targets = this.args.tree.getChildrenOfItem(this.parentId).filter((item) => item.id !== this.args.itemId);
    return Array.from({ length: targets.length + 1 }, (_, index) => {
      /**
       * Adding one to convert index to positions
       */
      return { label: String(index + 1), value: index + 1 };
    });
  }

  onParentChange = (event: Event) => {
    this.parentId = (event.target as HTMLSelectElement).value;
    this.position = this.positionOptions[0]!.value;
  };

  onPositionChange = (event: Event) => {
    this.position = Number((event.target as HTMLSelectElement).value);
  };

  onSubmit = () => {
    this.args.tree.dispatch({
      type: 'modal-move',
      itemId: this.args.itemId,
      targetId: this.parentId,
      /**
       * Subtract one to convert the position back to an index
       */
      index: this.position - 1,
    });
    this.args.onClose();
  };

  isSelected = (a: unknown, b: unknown) => a === b;

  <template>
    <ModalDialog @title="Move" @onClose={{@onClose}} @onSubmit={{this.onSubmit}} as |m|>
      <m.Body>
        {{#let (uniqueId) (uniqueId) as |parentId positionId|}}
          <div class="ex-field">
            <label class="ex-field__label" for={{parentId}}>Parent<span
                class="ex-field__required"
                aria-hidden="true"
              >*</span></label>
            {{! template-lint-disable no-autofocus-attribute }}
            <select
              class="ex-select"
              id={{parentId}}
              name="parent"
              required
              autofocus
              {{on "change" this.onParentChange}}
            >
              {{#each this.options as |opt|}}
                <option value={{opt.value}} selected={{this.isSelected opt.value this.parentId}}>
                  {{opt.label}}
                </option>
              {{/each}}
            </select>
          </div>
          <div class="ex-field">
            <label class="ex-field__label" for={{positionId}}>Position<span
                class="ex-field__required"
                aria-hidden="true"
              >*</span></label>
            <select
              class="ex-select"
              id={{positionId}}
              name="position"
              required
              {{on "change" this.onPositionChange}}
            >
              {{#each this.positionOptions as |opt|}}
                <option value={{opt.value}} selected={{this.isSelected opt.value this.position}}>
                  {{opt.label}}
                </option>
              {{/each}}
            </select>
          </div>
        {{/let}}
      </m.Body>
      <m.Footer>
        <Button @appearance="subtle" {{on "click" @onClose}}>Cancel</Button>
        <Button @appearance="primary" @type="submit">Move</Button>
      </m.Footer>
    </ModalDialog>
  </template>
}

export default MoveDialog;
