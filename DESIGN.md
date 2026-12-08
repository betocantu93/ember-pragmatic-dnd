# ember-pragmatic-dnd: design

Ember bindings for Atlassian's [Pragmatic drag and drop](https://atlassian.design/components/pragmatic-drag-and-drop)
(`@atlaskit/pragmatic-drag-and-drop` 4.x and its optional packages), plus Glimmer ports of its two
React-only packages (`react-drop-indicator`, `react-accessibility`).
Design date: 2026-12-08. Status: M0–M4 implemented; CI green on all 8 Ember scenarios and 3 browsers (section 9).

Reference checkout: `atlassian/pragmatic-drag-and-drop` at `d5913ed39fcfddf52c3d6f5a7c61acd0900a9d82`
(2026-12-03), the commit pinned in `tests/playwright/UPSTREAM.json`.

## 0. Is the port worth it? Is there one already?

**Prior art.** No maintained Ember adapter exists (checked 2026-12-08: npm search, GitHub search,
Ember Observer). The closest is `ember-draggable-modifiers` 1.0.0 (July 2024): an opinionated
sortable-list wrapper over Pragmatic **v1** (`sortable-item`, `draggable-item`, `drop-target`
modifiers and array helpers). It is not a 1:1 adapter (no monitors, external/text-selection
adapters, drop indicators, auto-scroll or tracked state), is pinned to v1 while upstream is at v4,
and has had no release in 2.5 years. `ember-drag-drop` is a different library.

**Value of the Ember layer.** Pragmatic's core is framework-agnostic, so a thin "import and pass
through" layer would not justify a package. This one does real work:

1. **Lifetime.** Every upstream registration (`draggable`, `dropTargetFor*`, `autoScrollFor*`,
   monitors) returns a cleanup function the app must call. The modifiers tie registration to the
   element's lifetime and monitors to an owner (`this`), with `@ember/destroyable`.
2. **Live args without re-registration** (section 3). React re-registers on every dependency change;
   the modifiers register once and upstream reads the current template args when it needs them.
3. **Tracked drag state** (`DraggableState`, `DropTargetState`, `MonitorState`): templates update
   during a drag with no `set` calls, and only on lifecycle changes, not every pointer move.
4. **Component ports.** `@atlaskit/pragmatic-drag-and-drop-react-drop-indicator` (box, border,
   list-item, tree-item, group) and `@atlaskit/pragmatic-drag-and-drop-react-accessibility`
   (`DragHandleButton`, `DragHandleButtonSmall`) are React-only; they become Glimmer components
   with the same names, args and visuals.

## 1. Verified facts this design rests on

| Fact | Source |
|---|---|
| Core 4.0.0, hitbox 3.0.0, auto-scroll 3.2.1, flourish 3.2.5, live-region 2.1.0, react-drop-indicator 4.3.0, react-accessibility (in repo) | `npm view`, upstream `package.json`s |
| Core's published package uses per-directory `package.json` entry points (`adapter/element-adapter/`, `types/`, `utils/*`), no `exports` map, and `"sideEffects": true` | `npm pack @atlaskit/pragmatic-drag-and-drop@4.0.0` |
| `draggable()` and `make-drop-target` store the args object in a registry and read `args.canDrag`, `args.getData`, `args.onDrop`, ... at event time; `make-monitor` copies args (`{ ...args }`) | `core/src/adapter/element-adapter.ts`, `make-adapter/make-drop-target.ts:33`, `make-monitor.ts:44` |
| Auto-scroll's element registry stores the args object too; the window variant copies | `auto-scroll/src/over-element/make-api.ts:62,76` |
| Upstream's types are not generic over drag data (`Record<string, unknown>`); upstream recommends type guards over a symbol key | `core/src/internal-types.ts`, `constellation/.../01-typing-data` |
| `setCustomNativeDragPreview` calls `getOffset` in the next microtask so frameworks can render into the container first; Ember's autorun is microtask-scheduled and is queued before it | `drag-previews.mdx`, backburner |
| `@atlaskit/tokens` `token()` emits `var(--ds-*)` without fallback at runtime | `node -e "token('color.border.selected')"` |
| Upstream's Playwright specs import Atlassian-internal `@af/integration-testing` (`page.visitExample`, `toBeAccessible`, `fixTest`) | `*/__tests__/playwright/*.spec.ts` |
| `ember-pragmatic-dnd` is free on npm | `npm view` 404 |

## 2. Package layout and entry points

```
packages/ember-pragmatic-dnd/src/
├── index.ts                          # element adapter + state classes (most apps need only this)
├── adapter/
│   ├── element-adapter.ts            # draggable, dropTargetForElements, monitorForElements
│   ├── drop-target-for-external.ts   # dropTargetForExternal
│   ├── monitor-for-external.ts       # monitorForExternal
│   ├── drop-target-for-text-selection.ts
│   └── monitor-for-text-selection.ts
├── state.ts                          # DraggableState, DropTargetState, MonitorState
├── auto-scroll/{element,external,text-selection}.ts, auto-scroll/unsafe-overflow/*.ts
├── drop-indicator/{box,border,list-item,tree-item,group}.gts, types.ts, presets.ts
├── accessibility/{drag-handle-button,drag-handle-button-small}.gts
└── -private/                         # live-args, modifier factories, monitor, style sheet
```

Entry points mirror upstream's (`adapter/element-adapter`, `auto-scroll/element`, ...), and
`package.json#exports` maps `./*` to `dist/*.js`. The root entry point re-exports only the element
adapter: core declares `sideEffects: true`, so importing the external or text-selection adapter
mounts it; an app that only drags elements must not pay for them.

Tree-shaking: ESM only, `"sideEffects": ["./tests/**"]` (the published files contain no tests, so
the package is side-effect free; the entry is needed so Vite keeps the test modules in the addon's
own test build). No app-tree re-exports. Nothing runs at module evaluation: the two components that
need `:hover`/`:focus-visible` rules insert one `<style>` on first construction.

Dependencies: `ember-modifier`, `@embroider/addon-shim`, `decorator-transforms`. Peers:
`@atlaskit/pragmatic-drag-and-drop ^4` (a peer, not a dependency: two copies of core would mount two
adapters on `document`), `@atlaskit/pragmatic-drag-and-drop-hitbox ^3` (optional; only types, for
`list-item`/`tree-item` indicators), `@atlaskit/pragmatic-drag-and-drop-auto-scroll ^3` (optional;
for `auto-scroll/*`), `@glimmer/component`, `ember-source`.

## 3. API mapping

### 3.1 Element adapter

| Upstream | Ember | Notes |
|---|---|---|
| `draggable({ element, dragHandle, canDrag, getInitialData, getInitialDataForExternal, onGenerateDragPreview, onDragStart, onDrag, onDropTargetChange, onDrop })` | `<div {{draggable dragHandle= canDrag= getInitialData= ... state=}}>` | `element` is the modifier's element. `dragHandle` also accepts `null`. `state` is an optional `DraggableState` |
| `dropTargetForElements({ element, getData, canDrop, getDropEffect, getIsSticky, onDragEnter, onDragLeave, onGenerateDragPreview, onDragStart, onDrag, onDropTargetChange, onDrop })` | `<div {{dropTargetForElements getData= canDrop= ... state=}}>` | `state` is an optional `DropTargetState` |
| `monitorForElements({ canMonitor, on* })` → cleanup | `monitorForElements(this, { canMonitor, on* })` → `MonitorState` | registered immediately, removed when `this` is destroyed |
| `dropTargetForExternal`, `monitorForExternal` | same names, `ember-pragmatic-dnd/adapter/...` | no `onGenerateDragPreview`, as upstream |
| `dropTargetForTextSelection`, `monitorForTextSelection` | same names | as upstream |
| types `ElementDragPayload`, `ElementEventPayloadMap`, ... | re-exported | plus `DraggableArgs`, `ElementDropTargetArgs`, modifier arg and signature types |

**Live args.** The modifiers register once per element and pass upstream an object whose
properties are getters over the modifier's named args. Because upstream reads `args.x` when it needs
it (section 1), it always sees the current arg; an `undefined` arg is indistinguishable from an
omitted option, so upstream's defaults apply unchanged. Consequences: changing `getData` or
`canDrop` mid-drag takes effect on the next event, with no unregister/register churn (React re-runs
its effect and re-registers); `dragHandle` can come from a ref set after install. The modifiers
consume no tracked args, so they never re-run. Monitors copy their args upstream, so
`monitorForElements(this, args)` takes a plain object whose callbacks close over `this`.

**Event wrappers** only exist when needed: if neither a callback nor `state` is given for an event,
upstream sees `undefined` for it.

### 3.2 Tracked state (Ember-only addition)

| Class | Fields | Updated on |
|---|---|---|
| `DraggableState<TData>` | `status` (`idle` / `preview` / `dragging`), `isDragging`, `data`, `dropTargets`, `location` | preview, start, drop target change, drop |
| `DropTargetState<TData, DragType>` | `isDraggedOver`, `isInnermost`, `source`, `data` (= `self.data`, including hitbox data), `dropEffect` | enter, drop target change, leave, drop; on `onDrag` only when a value in `self.data` changed (shallow, symbol keys included) |
| `MonitorState<DragType>` | `isDragging`, `source`, `dropTargets`, `location` | start, drop target change, drop |

Nothing is written per pointer move unless it changed: a 1,000-card board re-renders the hovered
card's indicator when its closest edge flips, and nothing else (section 7).

`TData` types are what *your* `getInitialData`/`getData` return; they are declarations, as
upstream's own data is `Record<string, unknown>`. Upstream's recommended type guards still apply
to `source.data` in callbacks.

### 3.3 Optional packages

| Package | Ember | Why |
|---|---|---|
| hitbox (closest-edge, list-item, tree-item, reorder utils) | use directly | pure functions over data; nothing to wrap |
| auto-scroll | `{{autoScrollForElements}}`, `{{autoScrollForExternal}}`, `{{autoScrollForTextSelection}}`, `{{unsafeOverflowAutoScrollFor*}}` modifiers; `autoScrollWindowFor*(this, args)` | element registrations need lifetime + live args, like drop targets |
| flourish (`triggerPostMoveFlash`) | use directly | one function on an element |
| live-region (`announce`, `cleanup`) | use directly | call `cleanup` from `registerDestructor` |
| core utils (`combine`, `reorder`, `setCustomNativeDragPreview`, `preventUnhandled`, ...) | use directly | |
| react-drop-indicator | **ported**: `DropIndicator` from `ember-pragmatic-dnd/drop-indicator/{box,border,list-item,tree-item}`, `GroupDropIndicator` from `.../group` | React-only upstream |
| react-accessibility | **ported**: `DragHandleButton`, `DragHandleButtonSmall` from `ember-pragmatic-dnd/accessibility/*` | React-only upstream |
| react-beautiful-dnd-migration / -autoscroll, unit-testing | not ported | React-specific migration layers; unit-testing is jsdom polyfills |

### 3.4 Component args (props → args)

| Upstream | Ember |
|---|---|
| `<DropIndicator edge gap appearance colors type indent />` (box) | `<DropIndicator @edge @gap @appearance @colors @type @indent />` |
| `<DropIndicator appearance colors indent />` (border) | same args |
| `<DropIndicator instruction colors lineGap lineType />` (list-item) | `@instruction @colors @lineGap @lineType` |
| `<DropIndicator instruction colors />` (tree-item) | `@instruction @colors` |
| `<GroupDropIndicator isActive testId colors ref>` | `<GroupDropIndicator @isActive @testId @colors ...attributes>` + block |
| `<DragHandleButton label appearance isSelected testId type ref {...buttonProps}>` | `<DragHandleButton @label @appearance @isSelected @testId @type ...attributes>` |

## 4. Deliberate differences from upstream

1. **Monitors and window auto-scroll take an owner first** (`monitorForElements(this, args)`) and
   return `MonitorState` (or nothing) instead of a cleanup function. Ember's idiom for lifetimes.
2. **No re-registration on arg change** (3.1). Upstream semantics are preserved because upstream
   reads args lazily; this is observable only as "fewer registrations".
3. **Line terminal is a `<span>`, not `::before`.** The drop indicators use inline styles so they
   need no stylesheet import; inline styles cannot reach a pseudo-element. Same declarations, same
   geometry.
4. **Token fallbacks.** Indicator and handle colors are `var(--ds-*, <atlassian-light value>)`:
   apps with Atlassian themes get their theme, others get upstream's default look.
5. **`forwardRef` → `...attributes`.** Modifiers (`{{draggable}}`, `{{dropTargetForElements}}`) go
   straight on `GroupDropIndicator` and `DragHandleButton`.
6. **`DragHandleButton` styles** (`:hover`, `:active`, `:focus-visible` focus ring from
   `@atlaskit/focus-ring`) are one `<style>` inserted on first use.
7. **`{{draggable dragHandle=null}}`** is accepted (a ref not set yet), as "no handle".

## 5. Supported Ember

`ember-source >= 5.8` (peer). The addon's templates use no keywords that need Ember 7.1 (`on`, `fn`,
`hash` are not used in addon templates), only `@glimmer/tracking`, `@ember/destroyable`,
`ember-modifier` 4 and `@ember/template`'s `htmlSafe`. Tested with `@embroider/try`
(`packages/ember-pragmatic-dnd/.try.mjs`): 5.8 LTS and 5.12 LTS (compat build), 6.4 LTS, 6.8 LTS,
6.12 LTS, latest (7.4), beta, alpha. Docs and examples use Ember 7.4 and its template keywords.

## 6. Parity

### 6.1 Examples (upstream → Ember)

Every example lives at `examples/ember/app/examples/<upstream package>/<example>.gts`, is served at
`/examples/<package>/<example>` (the path the vendored specs visit) and is mounted live in the docs.

| Upstream example | Ember example | Vendored spec | Status (Chromium) |
|---|---|---|---|
| documentation/list.vr.ap.tsx | documentation/list.gts | list-menu-focus.spec.ts | 4/4 |
| documentation/board.vr.ap.tsx (+ pieces/board, data/people) | documentation/board.gts | board.spec.ts | 4/4 |
| documentation/tree.vr.ap.tsx (+ pieces/tree) | documentation/tree.gts | tree.spec.ts | 7/7 |
| documentation/tree-legacy.tsx (+ pieces/tree-legacy) | documentation/tree-legacy.gts | tree.spec.ts | 7/7 |
| documentation/grid.vr.ap.tsx | documentation/grid.gts | ember/documentation/grid.spec.ts | ported, own spec passes |
| documentation/table.vr.ap.tsx (+ pieces/table) | documentation/table.gts | own spec | ported, passes |
| documentation/drawing.tsx | documentation/drawing.gts | own spec | ported, passes |
| documentation/resizing.tsx | documentation/resizing.gts | own spec | ported, passes |
| documentation/virtual-list.tsx | documentation/virtual-list.gts | own spec | ported, passes (`@tanstack/virtual-core` instead of the React binding) |
| documentation/pieces/pinned-fields (current guidelines) | documentation/pinned-fields.gts | own spec | ported, passes |
| documentation/chess.tsx (+ pieces/chess) | documentation/chess.gts | own spec | ported, passes |
| documentation/pieces/getting-started/* (tutorial, 8 steps) | documentation/chess-step-1…8.gts | own spec | ported, passes |
| core/file.tsx | core/file.gts | external-files.spec.ts | 2/2 |
| core/post-drop-bug-fix-simple.tsx | core/post-drop-bug-fix-simple.gts | honey-pot.spec.ts, honey-pot-with-popover.spec.ts | 6/6 |
| core/iframe.tsx | core/iframe.gts | iframe.spec.ts | 7/7 |
| core/scroll-just-enough-into-view.tsx | core/scroll-just-enough-into-view.gts | scroll-just-enough-into-view.spec.ts | 3/3 |
| core/stickiness.tsx | core/stickiness.gts | stickiness.spec.tsx | 1/1 |
| core/text-selection.tsx | core/text-selection.gts | text-selection.spec.ts | 2/2 (the drag test only drives Firefox, upstream's own guard) |
| auto-scroll/over-element.tsx | auto-scroll/over-element.gts | over-element-smoke-test.spec.tsx | 1/1 |
| auto-scroll/unsafe-overflow-only.tsx | auto-scroll/unsafe-overflow-only.gts | unsafe-overflow-smoke-test.spec.tsx | 1/1 |
| react-accessibility/drag-handle-dropdown-menu.tsx | react-accessibility/drag-handle-dropdown-menu.gts | drag-handle-menu-focus.spec.tsx | 3/3 |
| react-drop-indicator constellation showcases (box edge/appearance/type/gap/indent/overlap, border, group, list-item ×2, tree-item) + colors.vr.ap | react-drop-indicator/*.gts | own spec (12 tests) | ported, passes |
| live-region/examples (basic, list-with-inline-buttons) | live-region/*.gts | own spec | ported, passes |
| flourish/examples/basic.tsx | flourish/basic.gts | own spec | ported, passes |
| (none: performance) | ember/performance.gts | ember/perf/performance.spec.ts | section 7 |

**Totals (CI).** Upstream's vendored specs, 13 files, 48 tests: **Chromium 48/48, WebKit 48/48,
Firefox 42/48 with 0 failures**: 4 skipped by upstream itself (`fixTest` on the iframe spec,
"Playwright bug when dragging from parent → iframe") and 2 listed in
`tests/playwright/shim/known-browser-failures.ts` (auto-scroll over-element hangs; honey-pot
"after a drag" is flaky). For both, a no-Ember control (`tests/playwright/ember/controls/`: plain DOM
calling upstream's functions directly) fails the same way on Firefox, so the cause is Firefox +
Playwright's drag emulation, not the Ember layer. Our own specs (`tests/playwright/ember/**`): all
pass on all three (perf runs on Chromium only).

Not ported (and why): `iframe-board`, `trello-like-board-iframe` (embed a separate React app),
`board-with-multi-drag`, `board-with-overflow-scroll`, `flash-prototype`, `deferred`,
`list-comparison`, guidelines variants (design-guideline galleries, not library behavior), and the
react-beautiful-dnd migration examples. Revisit after M4.

### 6.2 Tests

**Upstream Playwright specs, verbatim.** `scripts/sync-upstream-tests.mjs` vendors every spec under
`packages/{documentation,core,auto-scroll,react-accessibility}/__tests__/playwright/` (13 specs) and
the one upstream module they import at runtime, at the pinned commit, into
`tests/playwright/upstream/` at their upstream paths. `--check` (CI lint job) fails if one is
edited. `tests/playwright/shim/` provides the Atlassian-internal imports (`@af/integration-testing`:
`visitExample` → `/examples/<package>/<example>`, `toBeAccessible` → axe-core, `fixTest`;
`@atlassian/a11y-playwright-testing/skip-decorator`: no-op), mapped by `tsconfig.json#paths`.

**Upstream unit tests, ported to QUnit** with their test names (`tests/upstream/**`), through the
Ember modifiers instead of the raw functions: core `element/draggable/*`, `element/drop-target/*`,
`element/monitor/*`, the React "adding monitors during events" spec (as an Ember component),
`external/drop-targets`, `text-selection/drop-targets`, `resilient-against-multiple-cleanup-calls`,
and react-drop-indicator's `colors.test.tsx`. Harness: `tests/helpers/pdnd.ts` (upstream's
`_util.ts` + `raf-stub` + jest matchers, for a real browser).

Not ported: core tests of internals the Ember layer does not touch (honey-pot fix, Android,
dependency guardrails, iframe/window detection, external data parsing, public utils), hitbox,
auto-scroll and live-region unit suites (pure functions, used unwrapped), and react-drop-indicator's
`react-safety.test.tsx` (React suspense/strict mode/SSR hydration have no Ember equivalent).

**Counts.** 143 upstream unit tests, all names kept: 95 from 23 core spec files and 48 from react-drop-indicator's colors suite; with 8 Ember-only tests (state, live args, unregistering, auto-scroll), QUnit runs **152/152** on every `.try.mjs` scenario in CI: 5.8 and 5.12 LTS (compat build), 6.4, 6.8 and 6.12 LTS, latest, beta, alpha.

## 7. Performance

Upstream sells itself on performance (small core, no per-move React re-render). The Ember layer
adds: one getter object per registration; per event, a wrapper call that writes tracked state only
when a value changed. Measured on a 1,000-card board (`tests/playwright/ember/perf/`), same board
through ember-pragmatic-dnd vs. upstream's functions called by hand (`?mode=raw`), real pointer drag
across ~40 cards with auto-scroll, Chromium, 5 runs each:

| | raw upstream | ember-pragmatic-dnd |
|---|---|---|
| mount | ~430 ms | ~470 ms (+~10%) |
| frame time during drag, p50 / p95 | 16.7 / 16.7 ms | 16.7 / 16.7 ms |
| long tasks during drag | 0 | 0 |
| DOM mutations during drag | ~130 | ~130 |

The spec asserts behavior and that DOM work stays proportional to what changed (< 300 mutations);
timings are recorded, not thresholded.

## 8. Risks

| Risk | Mitigation |
|---|---|
| Upstream starts copying args (`{ ...args }`) in `draggable`/`dropTarget` | live getters would freeze at registration; the ported "changing args" tests fail loudly; fall back to re-registering on arg change |
| Two copies of core in an app | core is a peer dependency; documented |
| Custom drag preview timing (render into `container` before `getOffset`) | Ember autorun is a microtask queued before core's; covered by list/board examples |
| `htmlSafe` styles with user CSS sizes (`@gap`, `@indent`) | same trust model as upstream's inline `style`; documented |
| Firefox/WebKit only in CI (no local browsers) | CI matrix; browser-only failures proved with no-Ember controls before being listed as known |

## 9. Milestones

- **M0** Scaffold (monorepo, blueprint addon, DESIGN.md). Done.
- **M1** Core bindings: modifiers, monitors, tracked state, auto-scroll modifiers. Done.
- **M2** Drop indicator + drag handle ports; QUnit ports of upstream unit tests. Done (152/152).
- **M3** Examples (6.1) passing the vendored specs; 1,000-card performance check. Done (6.2 totals).
- **M4** Docs (42 pages, 48 live demos, smoke-tested), CI (lint, types, publint, tree-shaking check,
  try matrix, Playwright × 3 browsers, docs build + smoke), Pages deploy, publish workflow,
  RELEASE.md. Done; CI green. Publishing waits on the npm trusted publisher (RELEASE.md).

Open: the 2 known Firefox failures (re-check when Playwright updates its Firefox); examples not
ported (6.1 list);
`DragHandleButton` focus ring uses `:focus-visible` rather than `@atlaskit/focus-ring`'s exact styles.
