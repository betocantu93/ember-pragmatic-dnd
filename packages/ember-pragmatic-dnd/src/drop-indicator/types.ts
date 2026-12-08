/** The token roles used to color a drop indicator. Defaults to `standard`. */
export type Colors = 'standard' | 'dedicated';

/**
 * An edge of a drop target. Same as `Edge` from `@atlaskit/pragmatic-drag-and-drop-hitbox/types`
 * (upstream re-exports that one); declared here so `box` and `border` need no hitbox install.
 */
export type Edge = 'top' | 'right' | 'bottom' | 'left';

/** Any valid CSS size value, e.g. `"2px"`, `"4rem"`, `"var(--gap)"`. */
export type CSSSize = string;

/** Any valid CSS color value. */
export type CSSColor = string;

export type Appearance = 'default' | 'warning';
