/**
 * Port of `documentation/examples/drawing.tsx` (Pragmatic drag and drop's "Drawing" example): the
 * canvas is a draggable with the native drag preview disabled, and `onDrag` draws a line to the
 * pointer, in the selected color.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { htmlSafe } from '@ember/template';
import { modifier } from 'ember-modifier';
import type { TOC } from '@ember/component/template-only';
import { draggable, type ElementEventBasePayload } from 'ember-pragmatic-dnd';
import { disableNativeDragPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/disable-native-drag-preview';
import { preventUnhandled } from '@atlaskit/pragmatic-drag-and-drop/utils/prevent-unhandled';
import { Button } from '#app/lib/ui/button.gts';
import './drawing.css';

export const meta = { title: 'Drawing', upstream: 'documentation/examples/drawing.tsx' };

const swatchColorMap = {
  red: 'var(--ds-background-accent-red-subtle)',
  orange: 'var(--ds-background-accent-orange-subtle)',
  yellow: 'var(--ds-background-accent-yellow-subtle)',
  green: 'var(--ds-background-accent-green-subtle)',
  teal: 'var(--ds-background-accent-teal-subtle)',
  blue: 'var(--ds-background-accent-blue-subtle)',
  purple: 'var(--ds-background-accent-purple-subtle)',
  magenta: 'var(--ds-background-accent-magenta-subtle)',
};

type SwatchColor = keyof typeof swatchColorMap;

const swatchColors = Object.keys(swatchColorMap) as SwatchColor[];

// `@atlaskit/icon/core/check-mark`
const CheckIcon: TOC<object> = <template>
  <span class="ex-icon ex-icon--spacious" aria-hidden="true"><svg width="16" height="16" viewBox="0 0 16 16" fill="none"><path
        fill="currentColor"
        fill-rule="evenodd"
        clip-rule="evenodd"
        d="M14.04 3.22a.75.75 0 0 1 .05 1.06l-7.5 8.25a.75.75 0 0 1-1.08.03l-3.5-3.5 1.06-1.06 2.94 2.94 6.97-7.67a.75.75 0 0 1 1.06-.05"
      /></svg></span>
</template>;

// `@atlaskit/icon/core/delete`
const TrashIcon: TOC<object> = <template>
  <span class="ex-icon" aria-hidden="true"><svg width="16" height="16" viewBox="0 0 16 16" fill="none"><path
        fill="currentColor"
        fill-rule="evenodd"
        clip-rule="evenodd"
        d="M6.5 0A1.75 1.75 0 0 0 4.75 1.75V3H1v1.5h1.07l.62 9.97A1.75 1.75 0 0 0 4.44 16h7.12a1.75 1.75 0 0 0 1.75-1.53l.62-9.97H15V3h-3.75V1.75A1.75 1.75 0 0 0 9.5 0zm3.25 3V1.75a.25.25 0 0 0-.25-.25h-3a.25.25 0 0 0-.25.25V3zM3.57 4.5l.62 9.88a.25.25 0 0 0 .25.12h7.12a.25.25 0 0 0 .25-.12l.62-9.88zM6.25 6v6.5h-1.5V6zm5 0v6.5h-1.5V6zm-2.5 0v6.5h-1.5V6z"
      /></svg></span>
</template>;

const swatchStyle = (color: SwatchColor) => htmlSafe(`background-color: ${swatchColorMap[color]}`);
const eq = (a: unknown, b: unknown) => a === b;

const Swatch: TOC<{ Args: { color: SwatchColor; isSelected: boolean; onSelect: () => void } }> = <template>
  <button
    type="button"
    class="drawing-swatch"
    aria-label={{@color}}
    aria-pressed={{if @isSelected "true" "false"}}
    style={{swatchStyle @color}}
    {{on "click" @onSelect}}
  >
    {{#if @isSelected}}<CheckIcon />{{/if}}
  </button>
</template>;

export default class DrawingExample extends Component {
  @tracked selectedColor: SwatchColor = 'red';
  canvas: HTMLCanvasElement | null = null;
  prevPoint: { x: number; y: number } | null = null;

  get ctx(): CanvasRenderingContext2D | null {
    return this.canvas?.getContext('2d') ?? null;
  }

  setupCanvas = modifier((canvas: HTMLCanvasElement) => {
    this.canvas = canvas;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    /**
     * A resize observer is used to keep the canvas dimensions in sync with its visual dimensions.
     *
     * The canvas dimensions (`canvas.width` and `canvas.height`) determine how large the drawable
     * area of the canvas is. The image on the canvas will be stretched to fit its visual size,
     * which is determined by CSS.
     *
     * A (useful) side effect of this resize observer is that the canvas will be cleared when the
     * browser is resized. This is because setting the canvas dimensions clears the canvas.
     */
    const resizeObserver = new ResizeObserver((entries) => {
      for (const { borderBoxSize } of entries) {
        const size = borderBoxSize?.[0];
        if (!size) return;
        // Saves the dynamic parts of the canvas context (brush color): resizing clears it.
        const { strokeStyle, shadowColor } = ctx;
        canvas.width = size.inlineSize;
        canvas.height = size.blockSize;
        // Reapplies the canvas context.
        Object.assign(ctx, {
          strokeStyle,
          shadowColor,
          lineCap: 'round',
          lineJoin: 'round',
          lineWidth: 12,
          shadowOffsetX: 0,
          shadowOffsetY: 0,
          shadowBlur: 2,
        });
      }
    });
    resizeObserver.observe(canvas);

    const onPointerDown = (event: PointerEvent) => {
      const { clientX, clientY } = event;
      const rect = canvas.getBoundingClientRect();
      ctx.beginPath();
      ctx.lineTo(clientX - rect.x, clientY - rect.y);
      ctx.stroke();
      ctx.closePath();
      this.prevPoint = { x: clientX, y: clientY };
    };
    canvas.addEventListener('pointerdown', onPointerDown);

    return () => {
      resizeObserver.disconnect();
      canvas.removeEventListener('pointerdown', onPointerDown);
      this.canvas = null;
    };
  });

  /** Applies the selected color (the canvas' CSS `color`) to the brush, whenever it changes. */
  applyColor = modifier((canvas: HTMLCanvasElement, [_color]: [SwatchColor]) => {
    const ctx = canvas.getContext('2d');
    if (!ctx) return;
    const color = getComputedStyle(canvas).getPropertyValue('color');
    ctx.strokeStyle = color;
    ctx.shadowColor = color;
  });

  onGenerateDragPreview = ({ nativeSetDragImage }: { nativeSetDragImage: DataTransfer['setDragImage'] | null }) => {
    disableNativeDragPreview({ nativeSetDragImage });
  };

  onDragStart = () => {
    preventUnhandled.start();
  };

  onDrag = ({ location }: ElementEventBasePayload) => {
    const { canvas, ctx, prevPoint } = this;
    if (!canvas || !ctx || !prevPoint) return;
    const { clientX, clientY } = location.current.input;
    const rect = canvas.getBoundingClientRect();
    ctx.beginPath();
    ctx.moveTo(prevPoint.x - rect.x, prevPoint.y - rect.y);
    ctx.lineTo(clientX - rect.x, clientY - rect.y);
    ctx.stroke();
    this.prevPoint = { x: clientX, y: clientY };
  };

  onDrop = () => {
    preventUnhandled.stop();
    this.ctx?.closePath();
  };

  selectColor = (color: SwatchColor) => {
    this.selectedColor = color;
  };

  clearCanvas = () => {
    const { canvas, ctx } = this;
    if (!canvas || !ctx) return;
    ctx.clearRect(0, 0, canvas.width, canvas.height);
  };

  get canvasStyle() {
    return htmlSafe(`color: ${swatchColorMap[this.selectedColor]}`);
  }

  <template>
    <div class="drawing-container">
      <div class="drawing-sidebar">
        <div class="drawing-swatches">
          {{#each swatchColors as |color|}}
            <Swatch
              @color={{color}}
              @isSelected={{eq color this.selectedColor}}
              @onSelect={{fn this.selectColor color}}
            />
          {{/each}}
        </div>
        <div class="drawing-divider"></div>
        <Button class="drawing-reset" {{on "click" this.clearCanvas}}>
          <:before><TrashIcon /></:before>
          <:default>Reset</:default>
        </Button>
      </div>
      <canvas
        class="drawing-canvas"
        width="800"
        height="400"
        style={{this.canvasStyle}}
        data-testid="drawing-canvas"
        {{this.setupCanvas}}
        {{this.applyColor this.selectedColor}}
        {{draggable
          onGenerateDragPreview=this.onGenerateDragPreview
          onDragStart=this.onDragStart
          onDrag=this.onDrag
          onDrop=this.onDrop
        }}
      ></canvas>
    </div>
  </template>
}
