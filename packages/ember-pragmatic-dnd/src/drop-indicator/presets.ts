import type { Appearance, CSSColor } from './types.ts';
import { token } from './internal/tokens.ts';

export const presetStrokeColors: { [TKey in Appearance]: CSSColor } = {
  default: token('color.border.selected'),
  warning: token('color.border.warning'),
};

export const presetStrokeWidth = token('border.width.selected');
