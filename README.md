# ember-pragmatic-dnd

[Pragmatic drag and drop](https://atlassian.design/components/pragmatic-drag-and-drop) for Ember:
modifiers, owner-bound monitors, tracked drag state, and Glimmer ports of Atlassian's drop indicators
and accessible drag handle. Atlassian's examples are ported one to one, and Atlassian's own Playwright
specs run against them unedited.

- Package: [`packages/ember-pragmatic-dnd`](packages/ember-pragmatic-dnd) (npm: `ember-pragmatic-dnd`)
- Docs with live examples: https://betocantu93.github.io/ember-pragmatic-dnd/
- Design, API mapping, parity tables: [DESIGN.md](DESIGN.md) · Releasing: [RELEASE.md](RELEASE.md)

## Parity

| | |
|---|---|
| Upstream Playwright specs (vendored verbatim, 13 files) | 48/48 on Chromium; Firefox and WebKit in CI |
| Upstream unit tests ported to QUnit (names kept) | 143, all passing; QUnit total 152/152 |
| Official examples ported | 24 examples + 8 tutorial steps + 12 drop-indicator showcases |
| 1,000-card board | same frame times and DOM work as raw upstream calls; mount ~10% slower |

## Layout

```
packages/ember-pragmatic-dnd   the addon (v2, Vite/rollup, .gts, ember-tsc)
examples/ember                 example ports, served at /examples/<upstream package>/<example>
docs                           VitePress site; demos mount the example files
tests/playwright               vendored upstream specs (upstream/), shim/, our specs (ember/), docs smoke
scripts                        sync-upstream-tests.mjs, check-tree-shaking.mjs, gen-ads-tokens.mjs
```

## Develop

```sh
pnpm install
pnpm build                     # the addon's dist (examples and docs consume it)
pnpm test                      # QUnit (CHROME_BIN=... if Chrome is not on PATH)
pnpm --filter ember-examples dev
pnpm --filter playwright test --project=chromium   # starts the examples app itself
pnpm docs:dev
pnpm sync:e2e --ref <sha>      # move the upstream pin; pnpm sync:e2e:check verifies vendored files
```

MIT. Pragmatic drag and drop is © Atlassian, Apache-2.0.
