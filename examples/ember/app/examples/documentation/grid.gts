/**
 * Port of `documentation/examples/grid.vr.ap.tsx` (Pragmatic drag and drop's "Grid" example): a
 * grid of images where dropping one image on another swaps them.
 *
 * The images live in `examples/ember/public/icons/` (upstream: `documentation/examples/icons/`).
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import type Owner from '@ember/owner';
import { draggable, dropTargetForElements, monitorForElements } from 'ember-pragmatic-dnd';
import './grid.css';

export const meta = { title: 'Grid', upstream: 'documentation/examples/grid.vr.ap.tsx' };

const icon = (name: string) => `${import.meta.env.BASE_URL}icons/${name}.png`;

type State = 'idle' | 'dragging' | 'over';

type Source = { data: Record<string | symbol, unknown> };

class Item extends Component<{ Args: { src: string; instanceId: symbol } }> {
  @tracked state: State = 'idle';

  getInitialData = () => ({ type: 'grid-item', src: this.args.src, instanceId: this.args.instanceId });
  getData = () => ({ src: this.args.src });
  getIsSticky = () => true;
  canDrop = ({ source }: { source: Source }) =>
    source.data['instanceId'] === this.args.instanceId &&
    source.data['type'] === 'grid-item' &&
    source.data['src'] !== this.args.src;

  setState = (state: State) => () => {
    this.state = state;
  };

  <template>
    <img
      class="grid-item grid-item--{{this.state}}"
      src={{@src}}
      alt=""
      data-testid="grid-item"
      {{draggable
        getInitialData=this.getInitialData
        onDragStart=(this.setState "dragging")
        onDrop=(this.setState "idle")
      }}
      {{dropTargetForElements
        getData=this.getData
        getIsSticky=this.getIsSticky
        canDrop=this.canDrop
        onDragEnter=(this.setState "over")
        onDragLeave=(this.setState "idle")
        onDrop=(this.setState "idle")
      }}
    />
  </template>
}

export default class Grid extends Component {
  @tracked items: string[] = ['battery', 'drill', 'koala', 'ui', 'wallet', 'yeti'].map(icon);
  instanceId = Symbol('instance-id');

  constructor(owner: Owner, args: object) {
    super(owner, args);
    monitorForElements(this, {
      canMonitor: ({ source }) => source.data['instanceId'] === this.instanceId,
      onDrop: ({ source, location }) => {
        const destination = location.current.dropTargets[0];
        if (!destination) return;
        const destinationSrc = destination.data['src'];
        const startSrc = source.data['src'];
        if (typeof destinationSrc !== 'string') return;
        if (typeof startSrc !== 'string') return;
        // swapping item positions
        const items = this.items;
        const updated = [...items];
        updated[items.indexOf(startSrc)] = destinationSrc;
        updated[items.indexOf(destinationSrc)] = startSrc;
        this.items = updated;
      },
    });
  }

  <template>
    <div class="grid-example">
      {{#each this.items key="@identity" as |src|}}
        <Item @src={{src}} @instanceId={{this.instanceId}} />
      {{/each}}
    </div>
  </template>
}
