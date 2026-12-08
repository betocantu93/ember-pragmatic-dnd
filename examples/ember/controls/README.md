# Vanilla controls

Plain DOM pages that call upstream's functions directly, with no Ember (and no ember-pragmatic-dnd).
They mirror an Ember example closely enough that `tests/playwright/ember/controls/*.spec.ts` can run
an upstream spec's steps against both. When an upstream spec fails on one browser, the control says
whether the Ember layer is involved: if the control fails the same way, it isn't.

Served by the examples app's Vite dev server at `/controls/<name>.html`.
