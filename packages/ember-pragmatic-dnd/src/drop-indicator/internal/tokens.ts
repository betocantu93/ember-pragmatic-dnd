/**
 * The Atlassian Design System tokens the drop indicators use, as CSS: `var(--ds-*, <fallback>)`.
 *
 * Upstream calls `token('color.border.selected')` from `@atlaskit/tokens`, which emits
 * `var(--ds-border-selected)` and relies on Atlassian's build to add a fallback. Ember apps rarely
 * load ADS themes, so each token carries its value from the `atlassian-light` theme
 * (`@atlaskit/tokens` 20.x) as the fallback: apps with ADS themes get their theme, others get
 * upstream's default look. Override with the `--ds-*` custom properties for dark mode.
 */
const tokens = {
  'color.border.selected': 'var(--ds-border-selected, #1868DB)',
  'color.border.warning': 'var(--ds-border-warning, #E06C00)',
  'color.border.dropindicator': 'var(--ds-border-dropindicator, #357DE8)',
  'color.border.dropindicator.warning':
    'var(--ds-border-dropindicator-warning, #E06C00)',
  'border.width.selected': 'var(--ds-border-width-selected, 0.125rem)',
  'color.background.information': 'var(--ds-background-information, #E9F2FE)',
  'color.background.droptarget': 'var(--ds-background-droptarget, #E9F2FE)',
  'radius.xsmall': 'var(--ds-radius-xsmall, 0.125rem)',
  'space.075': 'var(--ds-space-075, 0.375rem)',
} as const;

export type TokenName = keyof typeof tokens;

export function token<T extends TokenName>(name: T): (typeof tokens)[T] {
  return tokens[name];
}
