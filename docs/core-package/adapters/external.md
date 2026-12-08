---
title: External adapter
description: Respond to drags that started outside the window, such as files from the operating system or text from another app, with dropTargetForExternal and monitorForExternal.
---

# External adapter

The external adapter listens and responds to:

- drags that started in the operating system (for example files)
- drags that started in other `window`s, including child `<iframe>`s

It has two pieces:

- `{{dropTargetForExternal}}`: marks an element as a [drop target](../drop-targets) for external
  entities
- `monitorForExternal(this, args)`: a [monitor](../monitors) for external drags anywhere

```ts
import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external';
import { monitorForExternal } from 'ember-pragmatic-dnd/adapter/monitor-for-external';
```

Importing either one mounts the external adapter (it listens on `document`), which is why they have
their own entry points.

The core package has helpers for common kinds of native data: [files](#files), [text](#text),
[URLs](#urls), [HTML](#html) and [custom media types](#custom-media-types). [`some`](#filtering-by-native-data-types)
combines several of their predicates.

## Drop target for external

The default `dropEffect` of an external drop target is `"copy"`: moving data into the window from
outside generally makes a copy of it. Change it with `getDropEffect`.

```gts
import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external';

const log = () => console.log('Some external data was dragged over me');

<template>
  <div {{dropTargetForExternal onDragEnter=log}}>Drop here</div>
</template>
```

It takes the same arguments as every [drop target](../drop-targets#arguments), including `state=`
with a `DropTargetState<TData, ExternalDragType>`.

## Monitor for external

```ts
import Component from '@glimmer/component';
import { monitorForExternal } from 'ember-pragmatic-dnd/adapter/monitor-for-external';

export default class Uploads extends Component {
  externalDrag = monitorForExternal(this, {
    onDragStart: () => console.log('An external drag entered the window'),
  });
}
```

`this.externalDrag` is a tracked `MonitorState<ExternalDragType>`.

## Filtering by native data types

To make a drop target or monitor active only when a certain kind of data is dragged, pass a
predicate to `canDrop` or `canMonitor`:

```gts
import Component from '@glimmer/component';
import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external';
import { monitorForExternal } from 'ember-pragmatic-dnd/adapter/monitor-for-external';
import { containsFiles } from '@atlaskit/pragmatic-drag-and-drop/utils/contains-files';

export default class FileZone extends Component {
  fileDrag = monitorForExternal(this, { canMonitor: containsFiles });

  <template>
    <div class={{if this.fileDrag.isDragging "ready"}} {{dropTargetForExternal canDrop=containsFiles}}>
      Drop files here
    </div>
  </template>
}
```

`some()` returns `true` when any of its predicates does (like `Array.prototype.some`):

```ts
import { some } from '@atlaskit/pragmatic-drag-and-drop/utils/some';
import { containsFiles } from '@atlaskit/pragmatic-drag-and-drop/utils/contains-files';
import { containsText } from '@atlaskit/pragmatic-drag-and-drop/utils/contains-text';

const filesOrText = some(containsFiles, containsText);
// {{dropTargetForExternal canDrop=filesOrText}}
// monitorForExternal(this, { canMonitor: filesOrText })
```

You can also write your own predicates.

## Events

External drags skip some of the [standard events](../events):

- `onGenerateDragPreview` does not fire on external drop targets or monitors: the preview was
  generated outside the window.
- `onDragStart` does not fire on external drop targets: an external drag can never _start_ inside a
  drop target of this window.

If a drop target needs to know when an external drag enters the window, use a monitor next to it:

```gts
import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external';
import { monitorForExternal } from 'ember-pragmatic-dnd/adapter/monitor-for-external';

export default class Zone extends Component {
  constructor(owner: Owner, args: object) {
    super(owner, args);
    monitorForExternal(this, {
      onDragStart: () => console.log('a file is entering the window'),
      onDrop: () => console.log('the drag is finished'),
    });
  }

  enter = () => console.log('the user is over this drop target');
  leave = () => console.log('the user is no longer over this drop target');
  drop = () => console.log('the user dropped on this drop target (or a child drop target)');

  <template>
    <div {{dropTargetForExternal onDragEnter=this.enter onDragLeave=this.leave onDrop=this.drop}}></div>
  </template>
}
```

Here `MonitorState` often saves the callbacks: `isDragging` is `true` from the moment an external
drag enters the window.

## Extracting data

The platform's security model lets you see which _types_ of data are dragged (such as
`"text/plain"`) during a drag, but the data itself only in a successful drop (`onDrop`).

```gts
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external';
import type { ExternalDropTargetEventBasePayload } from '@atlaskit/pragmatic-drag-and-drop/adapter/external-adapter-types';
import { some } from '@atlaskit/pragmatic-drag-and-drop/utils/some';
import { containsFiles } from '@atlaskit/pragmatic-drag-and-drop/utils/contains-files';
import { getFiles } from '@atlaskit/pragmatic-drag-and-drop/utils/get-files';
import { containsText } from '@atlaskit/pragmatic-drag-and-drop/utils/contains-text';
import { getText } from '@atlaskit/pragmatic-drag-and-drop/utils/get-text';

const canDrop = some(containsFiles, containsText);

export default class Inbox extends Component {
  @tracked files: File[] = [];
  @tracked text: string | null = null;

  onDrop = ({ source }: ExternalDropTargetEventBasePayload) => {
    this.files = getFiles({ source });
    this.text = getText({ source });
  };

  <template>
    <div {{dropTargetForExternal canDrop=canDrop onDrop=this.onDrop}}>Drop files or text</div>
  </template>
}
```

Use the helpers (`getFiles`, `getText`, ...) rather than reading `source` directly. `source.items`
is only populated in `onDrop`, and only when the user drops on a drop target (including one kept
active by [stickiness](../drop-targets#getissticky)); otherwise it is `[]`.

## Cross-domain dragging and iframes

The external adapter lets the user drag data between your window, other web windows and native
applications. All browsers allow dragging:

- from a page to another tab, on the same or a different domain
- from a page to native applications
- from a page to a child `<iframe>` on the same domain, and between same-domain child `<iframe>`s
- from a page to an `<iframe>` (any domain) in a different tab (any domain)

Chrome (122) and Safari (14.3.1) do **not** allow dragging from a page to a child `<iframe>` on a
_different_ domain, or from a child `<iframe>` to its parent page on a different domain
([Chrome discussion](https://issues.chromium.org/issues/40077680#comment20)).

The demo below renders a draggable (which attaches external text data) and an external drop target,
in the page and again inside a same-domain `<iframe>`. Drag between them in either direction.

<EmberDemo name="core/iframe" />

## Blocking unhandled external drags

By default, dropping some external entities (such as files) on a page that does not handle the drop
opens them in a new tab. If your page has external drop targets, you usually want drops elsewhere
to be ignored instead. Use [`preventUnhandled`](../utilities#preventunhandled) for that.

## Files

Accessibility: alongside a file drop target, also provide a native `<input type="file" />` so people
using assistive technologies can upload files.

<EmberDemo name="core/file" />

`containsFiles` tells whether files are being dragged (other kinds of data can be dragged at the
same time). `getFiles` extracts them from a drop; it returns `[]` when no files were dragged.

```ts
import { containsFiles } from '@atlaskit/pragmatic-drag-and-drop/utils/contains-files';
import { getFiles } from '@atlaskit/pragmatic-drag-and-drop/utils/get-files';

onDrop = ({ source }: ExternalDropTargetEventBasePayload) => {
  const files: File[] = getFiles({ source });
};
```

## Text

`containsText` and `getText` work with `"text/plain"` data. `getText` returns `null` when there is
none.

```ts
import { containsText } from '@atlaskit/pragmatic-drag-and-drop/utils/contains-text';
import { getText } from '@atlaskit/pragmatic-drag-and-drop/utils/get-text';

const text: string | null = getText({ source });
```

## URLs

`containsURLs` and `getURLs` work with `"text/uri-list"` data. Several URLs can be dragged at once;
`getURLs` returns `[]` when there are none.

```ts
import { containsURLs } from '@atlaskit/pragmatic-drag-and-drop/utils/contains-ur-ls';
import { getURLs } from '@atlaskit/pragmatic-drag-and-drop/utils/get-ur-ls';

const urls: string[] = getURLs({ source });
```

## HTML

`containsHTML` and `getHTML` work with `"text/html"` data. `getHTML` returns `null` when there is
none.

```ts
import { containsHTML } from '@atlaskit/pragmatic-drag-and-drop/utils/contains-html';
import { getHTML } from '@atlaskit/pragmatic-drag-and-drop/utils/get-html';

const html: string | null = getHTML({ source });
```

## Custom media types

Native drag data is a set of strings keyed by _media type_ (formerly "MIME type"), such as
`{ "text/plain": "hello world" }`. Common media types (`"text/plain"`, `"text/uri-list"`) let other
applications know what to do with the data. Your own media type is a strong hint of what kind of
entity is being dragged:

```ts
{
  // fallback: a link to the card
  'text/uri-list': card.url,
  // a card from our app is being dragged
  'application/vnd.trello-card-id': card.id,
}
```

Things to keep in mind:

- During a drag only the media types (`source.types`) are visible (a platform limitation). After a
  successful drop you can read the data with `source.getStringData(mediaType)` or `source.items`.
- Custom media types are visible to every external application the user drags over, and the data to
  any application they drop on. Don't expose sensitive data.

### Naming

Browsers don't seem to enforce these conventions, but they help compatibility:

- **vendor tree** (`vnd.`) for publicly available apps: `"application/vnd.trello-card-id"`
- **personal or vanity tree** (`prs.`) for non-public or experimental types: `"image/prs.btif"`
- **unregistered tree** (`x.`) for private environments: `"application/x.trello-card-id"`

A suffix adds information about the format: `"text/plain+json"` (same as `"application/json"`),
`"application/vnd.trello-card+json"`. See [media types](https://en.wikipedia.org/wiki/Media_type).

### Attaching and consuming custom media

Attach it from a `{{draggable}}` with `getInitialDataForExternal`, and read it in another window
with an external drop target:

```gts
import { draggable } from 'ember-pragmatic-dnd';

const external = (card: { id: string }) => () => ({ 'application/vnd.trello-card-id': card.id });

<template>
  <div {{draggable getInitialDataForExternal=(external @card)}}>{{@card.title}}</div>
</template>
```

```gts
import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external';
import type {
  ExternalDropTargetEventBasePayload,
  ExternalDropTargetGetFeedbackArgs,
} from '@atlaskit/pragmatic-drag-and-drop/adapter/external-adapter-types';

const type = 'application/vnd.trello-card-id';
// only allow dropping when a card is dragged
const canDrop = ({ source }: ExternalDropTargetGetFeedbackArgs) => source.types.includes(type);
const onDrop = ({ source }: ExternalDropTargetEventBasePayload) => {
  const cardId = source.getStringData(type);
  if (cardId == null) return;
  // do the drop operation
};

<template>
  <div {{dropTargetForExternal canDrop=canDrop onDrop=onDrop}}>Drop a card</div>
</template>
```

Native applications have their own ways of reading externally sourced drag data.

## Types

All events on drop targets and monitors receive this base payload:

```ts
type ExternalEventBasePayload = {
  location: DragLocationHistory;
  source: ExternalDragPayload;
};

type ExternalDragPayload = {
  /** The media types being dragged, e.g. ["text/plain", "text/html"] */
  types: NativeMediaType[];
  /** The entities being dragged. Only populated in `onDrop` (see above) */
  items: DataTransferItem[];
  /**
   * The data for a media type: `null` when there is none (and for 'Files': use getFiles),
   * `""` when the empty string was explicitly set. Only meaningful in `onDrop`.
   */
  getStringData: (mediaType: string) => string | null;
};

type NativeMediaType = 'text/uri-list' | 'text/plain' | 'text/html' | 'Files' | string;
```

Drop target events add `self: DropTargetRecord`. Feedback functions (`canDrop`, `getData`,
`getDropEffect`, `getIsSticky`) receive `{ input, source, element }`, and `canMonitor` receives
`{ initial, source }`.

```ts
import type {
  NativeMediaType,
  ExternalDragPayload,
  ExternalEventBasePayload,
  ExternalEventPayloadMap,
  ExternalDropTargetEventBasePayload,
  ExternalDropTargetEventPayloadMap,
  ExternalDropTargetGetFeedbackArgs,
  ExternalMonitorGetFeedbackArgs,
} from '@atlaskit/pragmatic-drag-and-drop/adapter/external-adapter-types';
```

The Ember entry points export the modifier's types: `ExternalDropTargetArgs` (upstream's options),
`ExternalDropTargetModifierArgs` and `ExternalMonitorArgs`.

Adapted from [Pragmatic drag and drop's docs](https://atlassian.design/components/pragmatic-drag-and-drop/core-package/adapters/external/about) (Apache-2.0).
