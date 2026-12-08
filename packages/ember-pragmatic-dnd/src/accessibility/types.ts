export type DragHandleButtonAppearance = 'default' | 'subtle' | 'selected';

export interface DragHandleButtonArgs {
  /** The base styling to apply to the button */
  appearance?: DragHandleButtonAppearance;
  /** Text used to describe what the button is in context */
  label: string;
  /** Change the style to indicate the button is selected */
  isSelected?: boolean;
  /**
   * A unique string that appears as a data attribute `data-testid` in the rendered code, serving
   * as a hook for automated tests
   */
  testId?: string;
  /** The button's `type`. Defaults to `button` (a `submit` only makes sense in a form). */
  type?: 'button' | 'submit' | 'reset';
}
