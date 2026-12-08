import Component from '@glimmer/component';
import { htmlSafe } from '@ember/template';
import type { SafeString } from '@ember/template';
import type { CSSColor, CSSSize, Edge } from '../types.ts';
import { presetStrokeColors, presetStrokeWidth } from '../presets.ts';

export type LineType = 'terminal' | 'no-terminal' | 'terminal-no-bleed';
type Orientation = 'horizontal' | 'vertical';

const edgeToOrientationMap: Record<Edge, Orientation> = {
  top: 'horizontal',
  bottom: 'horizontal',
  left: 'vertical',
  right: 'vertical',
};

/*
 * Upstream styles the line with Compiled `cssMap`s and draws the terminal with `&::before`.
 * Inline styles cannot reach a pseudo-element, so the terminal is a child `<span>` with the same
 * declarations: no stylesheet to import, same geometry (both are positioned against the line).
 */
const baseStyles =
  'display: block; position: absolute; z-index: 1; pointer-events: none; background-color: var(--stroke-color);';

const orientationStyles: Record<Orientation, string> = {
  horizontal:
    'height: var(--stroke-width); inset-inline-start: var(--line-main-axis-start); inset-inline-end: 0;',
  // For now, vertical lines will always have the terminal on the top.
  vertical:
    'width: var(--stroke-width); top: var(--line-main-axis-start); bottom: 0;',
};

const edgeStyles: Record<Edge, string> = {
  top: 'top: var(--main-axis-offset);',
  right: 'right: var(--main-axis-offset);',
  bottom: 'bottom: var(--main-axis-offset);',
  left: 'left: var(--main-axis-offset);',
};

const terminalBaseStyles =
  'display: var(--terminal-display); position: absolute; box-sizing: border-box; width: var(--terminal-diameter); height: var(--terminal-diameter); border-width: var(--stroke-width); border-style: solid; border-color: var(--stroke-color); border-radius: 50%;';

const terminalOrientationStyles: Record<Orientation, string> = {
  horizontal: 'inset-inline-start: var(--terminal-main-axis-start);',
  vertical: 'top: var(--terminal-main-axis-start);',
};

const terminalEdgeStyles: Record<Edge, string> = {
  top: 'top: var(--terminal-cross-axis-offset);',
  right: 'right: var(--terminal-cross-axis-offset);',
  bottom: 'bottom: var(--terminal-cross-axis-offset);',
  left: 'left: var(--terminal-cross-axis-offset);',
};

const lineStartFrom: {
  [TKey in LineType]: (args: { indent: string }) => string;
} = {
  // - half the terminal bleeding out the containing element
  // - half the terminal inside the containing element (we need to position the line next to this)
  terminal: ({ indent }) => `calc(var(--terminal-radius) + ${indent})`,
  // The full terminal is inside the containing element (we need to position the line next to this)
  'terminal-no-bleed': ({ indent }) =>
    `calc(var(--terminal-diameter) + ${indent})`,
  // No terminal to worry about, line should take up all the space
  'no-terminal': ({ indent }) => indent,
};

export interface LineSignature {
  Args: {
    edge: Edge;
    indent?: CSSSize;
    gap?: CSSSize;
    strokeColor?: CSSColor;
    strokeWidth?: CSSSize;
    type?: LineType;
  };
}

export default class Line extends Component<LineSignature> {
  get orientation(): Orientation {
    return edgeToOrientationMap[this.args.edge];
  }

  get style(): SafeString {
    const {
      edge,
      gap = '0px',
      indent = '0px',
      strokeColor = presetStrokeColors.default,
      strokeWidth = presetStrokeWidth,
      type = 'terminal',
    } = this.args;
    const vars = [
      // ## All
      `--stroke-color: ${strokeColor};`,
      `--stroke-width: ${strokeWidth};`,
      // Shift line and terminal on the main access to account for gaps between items
      `--main-axis-offset: calc(-0.5 * (${gap} + var(--stroke-width)));`,
      // ## Line
      // If there is a terminal, we want the line to start from next to it
      `--line-main-axis-start: ${lineStartFrom[type]({ indent })};`,
      // ## Terminal
      `--terminal-display: ${type === 'no-terminal' ? 'none' : 'block'};`,
      '--terminal-diameter: calc(var(--stroke-width) * 4);',
      '--terminal-radius: calc(var(--terminal-diameter) / 2);',
      // The terminal is rendered relative to the line: pull it backwards so it sits before the
      // start of the line
      '--terminal-main-axis-start: calc(-1 * var(--terminal-diameter));',
      // Pull the terminal backwards on the cross axis so its center lines up with the line's
      '--terminal-cross-axis-offset: calc(calc(var(--stroke-width) - var(--terminal-diameter)) / 2);',
    ].join(' ');
    return htmlSafe(
      `${vars} ${baseStyles} ${orientationStyles[this.orientation]} ${edgeStyles[edge]}`,
    );
  }

  get terminalStyle(): SafeString {
    return htmlSafe(
      `${terminalBaseStyles} ${terminalOrientationStyles[this.orientation]} ${terminalEdgeStyles[this.args.edge]}`,
    );
  }

  <template>
    <div style={{this.style}} data-drop-indicator="line"><span
        style={{this.terminalStyle}}
      ></span></div>
  </template>
}
