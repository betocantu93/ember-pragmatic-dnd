# Shims for Atlassian-internal test packages

The vendored specs in `../upstream/` import two packages that are internal to Atlassian's
monorepo. `../tsconfig.json` maps them (Playwright honors `paths`) to these files:

| Import | Shim | Notes |
|---|---|---|
| `@af/integration-testing` | `integration-testing.ts` | `test` (with `page.visitExample`), `expect` (with `toBeAccessible`), `fixTest`, `BROWSERS`, `Page`, `Locator` |
| `@atlassian/a11y-playwright-testing/skip-decorator` | `skip-decorator.ts` | no-op: the shim has no automatic a11y pass to skip |

`visitExample('pragmatic-drag-and-drop', '<package>', '<example>')` opens
`/examples/<package>/<example>`, the Ember port in `examples/ember/app/examples/<package>/<example>.gts`.

`known-browser-failures.ts` lists upstream tests that fail on one browser for reasons outside the
Ember layer (proved by the no-Ember controls in `../ember/controls/`), and marks them
expected-to-fail (`fail`) or skipped when flaky (`fixme`).
