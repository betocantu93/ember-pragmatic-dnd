import type { Appearance, Colors, CSSColor } from '../types.ts';
import { presetStrokeColors } from '../presets.ts';
import { token } from './tokens.ts';

const dedicatedStrokeColors: { [TKey in Appearance]: CSSColor } = {
  default: token('color.border.dropindicator'),
  warning: token('color.border.dropindicator.warning'),
};

export function getStrokeColor(
  appearance: Appearance,
  colors: Colors,
): CSSColor {
  return colors === 'dedicated'
    ? dedicatedStrokeColors[appearance]
    : presetStrokeColors[appearance];
}
