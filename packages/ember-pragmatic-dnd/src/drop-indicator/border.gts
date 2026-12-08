import type { TOC } from '@ember/component/template-only';
import Border from './internal/border.gts';
import { getStrokeColor } from './internal/get-stroke-color.ts';
import type { Appearance, Colors, CSSSize } from './types.ts';

export interface DropIndicatorSignature {
  Args: {
    appearance?: Appearance;
    /** Token roles to use. Defaults to `standard`. */
    colors?: Colors;
    indent?: CSSSize;
  };
}

function stroke(
  appearance: Appearance = 'default',
  colors: Colors = 'standard',
) {
  return getStrokeColor(appearance, colors);
}

/** A border drawn around the whole drop target (e.g. for "combine" or "make child"). */
export const DropIndicator: TOC<DropIndicatorSignature> = <template>
  <Border @strokeColor={{stroke @appearance @colors}} @indent={{@indent}} />
</template>;

export default DropIndicator;
