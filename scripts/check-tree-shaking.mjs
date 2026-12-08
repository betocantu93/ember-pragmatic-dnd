#!/usr/bin/env node
/**
 * Bundles tiny consumers of the built addon (packages/ember-pragmatic-dnd/dist) with Vite and
 * checks that each bundle contains what it imports and none of what it doesn't (DESIGN.md 2):
 * ESM + `sideEffects` + granular entry points must let a bundler drop unused exports.
 *
 *   pnpm build && node scripts/check-tree-shaking.mjs
 */
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const addonDir = fileURLToPath(new URL('../packages/ember-pragmatic-dnd/', import.meta.url));
const require = createRequire(join(addonDir, 'package.json'));
const { build } = await import(require.resolve('vite'));

// Markers: code that only exists in one module of the addon or upstream.
const MARKERS = {
  draggable: /getInitialDataForExternal/,
  monitor: /state\.isDragging\) state\._start/,
  dropTargetModifier: /function isOver/,
  states: /function shallowEqual/,
  externalAdapter: /typeKey: ['"]external['"]/,
  textSelectionAdapter: /typeKey: ['"]text-selection['"]/,
  autoScroll: /getOverflow/,
  box: /--terminal-diameter/,
  border: /--border-radius/,
  treeItem: /reparentIndent/,
  dragHandleButton: /data-pdnd-drag-handle-button/,
};

const cases = [
  {
    name: 'root entry, draggable only',
    code: `import { draggable } from 'ember-pragmatic-dnd'; console.log(draggable);`,
    has: ['draggable'],
    hasNot: ['externalAdapter', 'textSelectionAdapter', 'autoScroll', 'box', 'treeItem', 'dragHandleButton', 'monitor', 'dropTargetModifier'],
  },
  {
    name: 'box drop indicator only',
    code: `import { DropIndicator } from 'ember-pragmatic-dnd/drop-indicator/box'; console.log(DropIndicator);`,
    has: ['box'],
    hasNot: ['draggable', 'border', 'treeItem', 'externalAdapter', 'dragHandleButton', 'states'],
  },
  {
    name: 'external drop target only',
    code: `import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external'; console.log(dropTargetForExternal);`,
    has: ['externalAdapter'],
    hasNot: ['draggable', 'textSelectionAdapter', 'box', 'autoScroll'],
  },
];

const dir = mkdtempSync(join(tmpdir(), 'pdnd-shake-'));
const external = (id) => /^(@ember|@glimmer|ember-modifier|@embroider)\b/.test(id) || id === 'ember';
let failed = 0;
try {
  for (const c of cases) {
    const entry = join(dir, 'entry.js');
    writeFileSync(entry, c.code);
    const result = await build({
      root: dir,
      logLevel: 'silent',
      configFile: false,
      resolve: { alias: { 'ember-pragmatic-dnd': join(addonDir, 'dist') } },
      build: {
        write: false,
        minify: false,
        lib: { entry, formats: ['es'], fileName: 'out' },
        rollupOptions: { external },
      },
    });
    const out = [result].flat().flatMap((r) => r.output).map((o) => o.code ?? '').join('\n');
    const problems = [
      ...c.has.filter((m) => !MARKERS[m].test(out)).map((m) => `missing ${m}`),
      ...c.hasNot.filter((m) => MARKERS[m].test(out)).map((m) => `contains ${m}`),
    ];
    console.log(`${problems.length ? 'FAIL' : 'ok  '} ${c.name} (${(out.length / 1024).toFixed(1)} KiB)${problems.length ? `: ${problems.join(', ')}` : ''}`);
    failed += problems.length ? 1 : 0;
  }
} finally {
  rmSync(dir, { recursive: true, force: true });
}
process.exit(failed ? 1 : 0);
