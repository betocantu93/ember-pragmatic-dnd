---
layout: home

hero:
  name: ember-pragmatic-dnd
  text: Pragmatic drag and drop for Ember
  tagline: "Atlassian's fast, framework-agnostic drag and drop, with Ember modifiers, tracked drag state, drop indicators and accessible drag handles. pnpm add ember-pragmatic-dnd"
  image:
    src: /hero.webp
    alt: A kanban board built with ember-pragmatic-dnd, mid-drag, a card lifted and a blue drop indicator showing where it will land
  actions:
    - theme: brand
      text: Get started
      link: /get-started
    - theme: alt
      text: Tutorial
      link: /tutorial
    - theme: alt
      text: Examples
      link: /examples/

features:
  - title: Upstream's API, Ember's idioms
    details: "{{draggable}} and {{dropTargetForElements}} take Pragmatic's own options. Monitors live as long as your component. Args are read live, so nothing re-registers when they change."
  - title: Tracked drag state
    details: DraggableState, DropTargetState and MonitorState update your templates during a drag, only when something actually changed. No manual set calls.
  - title: Same examples, same tests
    details: Atlassian's board, list, tree and file examples are ported one to one, and upstream's own Playwright specs run against them, unedited, on Chromium, Firefox and WebKit.
---

<div class="vp-doc" style="margin-top: 48px">

## Try it

This is the board from Atlassian's examples, ported to Ember and rendered into the page: drag cards and columns, or use the action menus.

<EmberDemo name="documentation/board" />

## Examples

<div class="examples-grid">
  <a class="examples-card" href="./examples/list"><strong>List</strong><span>Reorder with a drag handle or its menu; drop indicator and announcements.</span></a>
  <a class="examples-card" href="./examples/board"><strong>Board</strong><span>Kanban: columns and cards both draggable.</span></a>
  <a class="examples-card" href="./examples/tree"><strong>Tree</strong><span>Reorder, nest and reparent with the tree-item hitbox.</span></a>
  <a class="examples-card" href="./examples/file"><strong>File</strong><span>Drop files from your computer.</span></a>
  <a class="examples-card" href="./examples/performance"><strong>1,000 cards</strong><span>A big board, measured.</span></a>
</div>

</div>
