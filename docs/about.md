---
title: About
description: What Pragmatic drag and drop is, what ember-pragmatic-dnd adds for Ember, and how the two relate.
---

# About

[Pragmatic drag and drop](https://atlassian.design/components/pragmatic-drag-and-drop) is Atlassian's
low-level drag and drop toolchain. It powers Trello, Jira and Confluence. It is built on the browser's
native drag and drop, so it works across scroll containers, windows and iframes, and between your app
and the user's desktop. Its core is about 4.7 kB and framework-agnostic: you register elements as
draggables and drop targets, and listen to a small set of events.

**ember-pragmatic-dnd** is the Ember layer:

| | Upstream | ember-pragmatic-dnd |
|---|---|---|
| Make an element draggable | `draggable({ element, ... })` in an effect, call the cleanup later | `<div {{draggable ...}}>` |
| Make an element a drop target | `dropTargetForElements({ element, ... })` | `<div {{dropTargetForElements ...}}>` |
| Watch all drags | `monitorForElements({ ... })`, call the cleanup later | `monitorForElements(this, { ... })` |
| Re-render during a drag | `setState` in callbacks | `state=` with `DraggableState` / `DropTargetState`, or `@tracked` |
| Drop indicators | React components | Glimmer components, same names and args |
| Accessible drag handle | React `DragHandleButton` | Glimmer `DragHandleButton` |

Everything else (hitbox, auto-scroll's options, live region, flourish, the core utilities) is used
straight from the `@atlaskit` packages: there is nothing to wrap.

## Why it is fast

Pragmatic does no work per pointer move unless your code asks for it: `getData()` runs while a drop
target is dragged over, and events fire on lifecycle changes. The Ember layer keeps that property: the
modifiers register once per element and never re-run, and the tracked state classes only write when a
value changed. On a [1,000-card board](./examples/performance), dragging across 40 cards shows the same
frame times and DOM work as hand-written upstream calls.

## Same examples, same tests

Atlassian's official examples (list, board, tree, file drop, auto-scroll, iframes, ...) are ported one
to one, and Atlassian's own Playwright specs for them run unedited against the Ember ports on Chromium,
Firefox and WebKit. Upstream's unit tests for the behavior this addon wraps are ported to QUnit with
their names, and run through the modifiers.

## Credits

Pragmatic drag and drop is © Atlassian, Apache-2.0. Much of this site adapts its documentation; each
adapted page links its source. ember-pragmatic-dnd is MIT licensed and not affiliated with Atlassian.
