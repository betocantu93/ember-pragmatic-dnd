---
title: Examples
description: Atlassian's official Pragmatic drag and drop examples, ported one to one to Ember, all live.
---

# Examples

Every example here is a port of one of Atlassian's [official examples](https://atlassian.design/components/pragmatic-drag-and-drop/examples),
one `.gts` file each, mounted live. Where upstream has a Playwright spec for an example, that spec runs
unedited against the Ember port in CI.

| Example | Upstream | Upstream spec |
|---|---|---|
| [List](./list) | `documentation/examples/list.vr.ap.tsx` | `list-menu-focus.spec.ts` |
| [Board](./board) | `documentation/examples/board.vr.ap.tsx` | `board.spec.ts` |
| [Grid](./grid) | `documentation/examples/grid.vr.ap.tsx` | |
| [Table](./table) | `documentation/examples/table.vr.ap.tsx` | |
| [Tree](./tree) | `documentation/examples/tree.vr.ap.tsx` | `tree.spec.ts` |
| [Tree (legacy)](./tree-legacy) | `documentation/examples/tree-legacy.tsx` | `tree.spec.ts` |
| [File](./file) | `core/examples/file.tsx` | `external-files.spec.ts` |
| [Drawing](./drawing) | `documentation/examples/drawing.tsx` | |
| [Resizing](./resizing) | `documentation/examples/resizing.tsx` | |
| [Virtual list](./virtual-list) | `documentation/examples/virtual-list.tsx` | |
| [Pinned fields](./pinned-fields) | `documentation/examples/pieces/pinned-fields` | |
| [Chess](./chess) | `documentation/examples/chess.tsx` | |
| [1,000 cards](./performance) | (performance check) | |

More ports live on the pages they illustrate: drop indicators on [Drop indicator](../optional-packages/drop-indicator),
auto-scroll on [Auto scroll](../optional-packages/auto-scroll), text selection, iframes and stickiness
in the [core package](../core-package/) pages.
