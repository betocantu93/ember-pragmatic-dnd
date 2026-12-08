# ember-pragmatic-dnd

[Pragmatic drag and drop](https://atlassian.design/components/pragmatic-drag-and-drop) for Ember:
Atlassian's fast, framework-agnostic drag and drop, with modifiers, owner-bound monitors, tracked
drag state, and Glimmer ports of its drop indicators and accessible drag handle.

**Docs and live examples: https://betocantu93.github.io/ember-pragmatic-dnd/**

```sh
pnpm add ember-pragmatic-dnd @atlaskit/pragmatic-drag-and-drop
```

```gts
import Component from '@glimmer/component';
import { draggable, dropTargetForElements, monitorForElements, DropTargetState } from 'ember-pragmatic-dnd';

export default class Board extends Component {
  drop = new DropTargetState();
  monitor = monitorForElements(this, {
    onDrop: ({ source, location }) => this.move(source.data, location.current.dropTargets[0]?.data),
  });

  getInitialData = () => ({ cardId: this.args.card.id });

  <template>
    <div {{draggable getInitialData=this.getInitialData}}>{{@card.title}}</div>
    <div class="column {{if this.drop.isDraggedOver 'over'}}" {{dropTargetForElements state=this.drop}}></div>
  </template>
}
```

| Upstream | Ember |
|---|---|
| `draggable({ element, ...args })` | `{{draggable ...args}}` |
| `dropTargetForElements / ForExternal / ForTextSelection({ element, ...args })` | `{{dropTargetForElements ...args}}` etc. |
| `monitorForElements(args)` → cleanup | `monitorForElements(this, args)` → tracked `MonitorState` |
| `autoScrollForElements({ element, ...args })` | `{{autoScrollForElements ...args}}` |
| React drop indicators (box, border, list-item, tree-item, group) | Glimmer components, same names and args |
| React `DragHandleButton` | Glimmer `DragHandleButton` |
| hitbox, live-region, flourish, core utils | use them directly |

Modifiers register once per element and read their args live, so changing an arg never
re-registers. `DraggableState`, `DropTargetState` and `MonitorState` keep templates current during a
drag, writing only when something changed.

## Compatibility

- Ember 5.8+ (tested on 5.8, 5.12, 6.4, 6.8, 6.12 LTS, latest, beta, alpha)
- `@atlaskit/pragmatic-drag-and-drop` 4.x (peer); hitbox 3.x and auto-scroll 3.x (optional peers)
- Embroider or ember-auto-import 2

## License

MIT. Pragmatic drag and drop is © Atlassian, Apache-2.0.
