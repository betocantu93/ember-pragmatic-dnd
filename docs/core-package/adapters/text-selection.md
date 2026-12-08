---
title: Text selection adapter
description: Listen and respond to text selections being dragged within the window, with the dropTargetForTextSelection modifier and monitorForTextSelection.
---

# Text selection adapter

The text selection adapter lets you listen and respond to text selections being dragged around a
`window`. It is separate from the [element adapter](./element) because a text selection is not an
element: it is whatever text the user selected.

It has two pieces:

- `{{dropTargetForTextSelection}}`: marks an element as a [drop target](../drop-targets) for text
  selection drags
- `monitorForTextSelection(this, args)`: a [monitor](../monitors) for text selection drags anywhere

```ts
import { dropTargetForTextSelection } from 'ember-pragmatic-dnd/adapter/drop-target-for-text-selection';
import { monitorForTextSelection } from 'ember-pragmatic-dnd/adapter/monitor-for-text-selection';
```

Importing either one mounts the text selection adapter (it listens on `document`), which is why they
have their own entry points.

Select some text below and drag it onto the drop target:

<EmberDemo name="core/text-selection" />

## Drop target for text selection

The default `dropEffect` of a text selection drop target is `"copy"`, since dragged text is usually
copied. Change it with `getDropEffect` if your drop target does something else.

```gts
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { dropTargetForTextSelection } from 'ember-pragmatic-dnd/adapter/drop-target-for-text-selection';
import type { TextSelectionDropTargetEventBasePayload } from '@atlaskit/pragmatic-drag-and-drop/adapter/text-selection-adapter-types';

export default class Quote extends Component {
  @tracked text = '';

  onDrop = ({ source }: TextSelectionDropTargetEventBasePayload) => {
    this.text = source.plain;
  };

  <template>
    <blockquote {{dropTargetForTextSelection onDrop=this.onDrop}}>
      {{if this.text this.text "Drop some text here"}}
    </blockquote>
  </template>
}
```

It takes the same arguments as every [drop target](../drop-targets#arguments), including `state=`
with a `DropTargetState<TData, TextSelectionDragType>`. It has no `onGenerateDragPreview`: the
browser draws the selection's preview.

## Monitor for text selection

```ts
import Component from '@glimmer/component';
import { monitorForTextSelection } from 'ember-pragmatic-dnd/adapter/monitor-for-text-selection';

export default class Editor extends Component {
  textDrag = monitorForTextSelection(this, {
    onDragStart: () => console.log('Dragging a text selection'),
  });
}
```

`this.textDrag` is a tracked `MonitorState<TextSelectionDragType>`: `isDragging` is `true` while any
text selection is dragged.

## Types

All events on drop targets and monitors receive this base payload:

```ts
type TextSelectionEventBasePayload = {
  location: DragLocationHistory;
  source: TextSelectionDragPayload;
};

type TextSelectionDragPayload = {
  /**
   * The `Text` node the user started the drag from. It does not contain the whole
   * selection: use `plain` or `HTML` for that.
   */
  target: Text;
  /** The plain text of the selection */
  plain: string;
  /** The HTML of the selection */
  HTML: string;
};
```

Drop target events add `self: DropTargetRecord`. Feedback functions (`canDrop`, `getData`,
`getDropEffect`, `getIsSticky`) receive `{ input, source, element }`, and `canMonitor` receives
`{ initial, source }`.

The types come from the core package:

```ts
import type {
  TextSelectionDragPayload,
  TextSelectionEventBasePayload,
  TextSelectionEventPayloadMap,
  TextSelectionDropTargetEventBasePayload,
  TextSelectionDropTargetEventPayloadMap,
  TextSelectionDropTargetGetFeedbackArgs,
  TextSelectionMonitorGetFeedbackArgs,
} from '@atlaskit/pragmatic-drag-and-drop/adapter/text-selection-adapter-types';
```

The Ember entry points export the modifier's types: `TextSelectionDropTargetArgs` (upstream's
options), `TextSelectionDropTargetModifierArgs` and `TextSelectionMonitorArgs`. Types shared by all
adapters are on the [utilities](../utilities#types) page.

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package/adapters/text-selection/about) (Apache-2.0).
