/**
 * Port of `documentation/examples/resizing.tsx` (Pragmatic drag and drop's "Resizing" example): the
 * sidebar's divider is a draggable (no native drag preview) whose `onDrag` resizes the sidebar.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { htmlSafe } from '@ember/template';
import { modifier } from 'ember-modifier';
import type { TOC } from '@ember/component/template-only';
import { draggable, type ElementEventBasePayload } from 'ember-pragmatic-dnd';
import type { DragLocationHistory } from '@atlaskit/pragmatic-drag-and-drop/types';
import { disableNativeDragPreview } from '@atlaskit/pragmatic-drag-and-drop/utils/disable-native-drag-preview';
import { preventUnhandled } from '@atlaskit/pragmatic-drag-and-drop/utils/prevent-unhandled';
import { ButtonItem, MenuGroup, MenuSection } from '#app/lib/ui/menu-group.gts';
import './resizing.css';

export const meta = { title: 'Resizing', upstream: 'documentation/examples/resizing.tsx' };

const icon = (name: string) => `${import.meta.env.BASE_URL}icons/${name}.png`;

const Icon: TOC<{ Args: { src: string; alt: string } }> = <template>
  <img class="resizing-icon" alt={{@alt}} src={{@src}} />
</template>;

const starred = [
  { icon: icon('yeti'), alt: 'Yeti', title: 'Navigation System', description: 'Next-gen software project' },
  { icon: icon('drill'), alt: 'Drill', title: 'Analytics Platform', description: 'Next-gen service desk' },
];
const recent = [
  { icon: icon('battery'), alt: 'Battery', title: 'Fabric Editor', description: 'Next-gen software project' },
  { icon: icon('cloud'), alt: 'Cloud', title: 'Content Services', description: 'Classic business project' },
  { icon: icon('wallet'), alt: 'Wallet', title: 'Trinity Mobile', description: 'Next-gen software project' },
  { icon: icon('koala'), alt: 'Koala', title: 'Customer Feedback', description: 'Classic service desk' },
  { icon: icon('ui'), alt: 'UI icon', title: 'Design System', description: 'Classic software project' },
];

// The list example we have here was lifted from packages/design-system/menu/examples/menu.tsx
const Menu: TOC<object> = <template>
  <MenuGroup>
    <MenuSection @title="Starred">
      {{#each starred as |item|}}
        <ButtonItem @description={{item.description}}>
          <:iconBefore><Icon @src={{item.icon}} @alt={{item.alt}} /></:iconBefore>
          <:default>{{item.title}}</:default>
        </ButtonItem>
      {{/each}}
    </MenuSection>
    <MenuSection @title="Recent">
      {{#each recent as |item|}}
        <ButtonItem @description={{item.description}}>
          <:iconBefore><Icon @src={{item.icon}} @alt={{item.alt}} /></:iconBefore>
          <:default>{{item.title}}</:default>
        </ButtonItem>
      {{/each}}
    </MenuSection>
    <MenuSection @hasSeparator={{true}}>
      <ButtonItem>View all projects</ButtonItem>
      <ButtonItem>Create project</ButtonItem>
    </MenuSection>
  </MenuGroup>
</template>;

const widths = { start: 260, min: 150, max: 450 };

function getProposedWidth({ initialWidth, location }: { initialWidth: number; location: DragLocationHistory }): number {
  const diffX = location.current.input.clientX - location.initial.input.clientX;
  const proposedWidth = initialWidth + diffX;
  // ensure we don't go below the min or above the max allowed widths
  return Math.min(Math.max(widths.min, proposedWidth), widths.max);
}

class Sidebar extends Component {
  // note: initial width could be an argument, just using local state for this example
  @tracked initialWidth = widths.start;
  @tracked state: 'idle' | 'dragging' = 'idle';
  content: HTMLElement | null = null;

  setContent = modifier((element: HTMLElement) => {
    this.content = element;
    return () => {
      this.content = null;
    };
  });

  get contentStyle() {
    return htmlSafe(`--local-initial-width: ${this.initialWidth}px`);
  }

  onGenerateDragPreview = ({ nativeSetDragImage }: { nativeSetDragImage: DataTransfer['setDragImage'] | null }) => {
    // we will be moving the line to indicate a drag: we can disable the native drag preview
    disableNativeDragPreview({ nativeSetDragImage });
    // we don't want any native drop animation for when the user does not drop on a drop target.
    // we want the drag to finish immediately
    preventUnhandled.start();
  };

  onDragStart = () => {
    this.state = 'dragging';
  };

  onDrag = ({ location }: ElementEventBasePayload) => {
    this.content?.style.setProperty(
      '--local-resizing-width',
      `${getProposedWidth({ initialWidth: this.initialWidth, location })}px`,
    );
  };

  onDrop = ({ location }: ElementEventBasePayload) => {
    preventUnhandled.stop();
    this.state = 'idle';
    this.initialWidth = getProposedWidth({ initialWidth: this.initialWidth, location });
    this.content?.style.removeProperty('--local-resizing-width');
  };

  <template>
    <div class="resizing-sidebar">
      <div
        class="resizing-sidebar__content {{if (isDragging this.state) 'resizing-no-pointer-events'}}"
        style={{this.contentStyle}}
        data-testid="resizing-sidebar"
        {{this.setContent}}
      >
        <Menu />
      </div>
      {{! Disabling the cursor on the sidebar line while dragging: otherwise the cursor can flash
          between resizing and the default cursor repeatedly }}
      <div
        class="resizing-sidebar__divider {{if (isDragging this.state) 'resizing-no-pointer-events'}}"
        data-testid="resizing-divider"
        {{draggable
          onGenerateDragPreview=this.onGenerateDragPreview
          onDragStart=this.onDragStart
          onDrag=this.onDrag
          onDrop=this.onDrop
        }}
      ></div>
    </div>
  </template>
}

const isDragging = (state: string) => state === 'dragging';

const itemIds = Array.from({ length: 40 }, (_, index) => `item: ${index}`);

const Content: TOC<object> = <template>
  <div class="resizing-content">
    <div class="resizing-grid">
      {{#each itemIds as |_itemId|}}
        <div class="resizing-item"></div>
      {{/each}}
    </div>
  </div>
</template>;

const Container: TOC<object> = <template>
  <div class="resizing-container">
    <Sidebar />
    <Content />
  </div>
</template>;

export default Container;
