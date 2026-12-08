# Release process

Only `packages/ember-pragmatic-dnd` is published. Every other workspace package (`docs`,
`ember-examples`, `playwright`) is private.

## How to release

1. Bump `version` in `packages/ember-pragmatic-dnd/package.json` and push to `main`.
2. When CI passes on that commit, `.github/workflows/publish.yml` sees the version is not on npm yet,
   stages it on npm with provenance, and creates the `v<version>` tag and GitHub release (notes
   generated from the commits).
3. Approve the staged version: npmjs.com → Staged Packages → Approve, or from a terminal
   `npm stage list ember-pragmatic-dnd` then `npm stage approve <stage-id>` (asks for 2FA). Until
   then `latest` stays on the previous version.

Pushes that don't change the version publish nothing. To retry a failed publish, run the Publish
workflow by hand (Actions → Publish → Run workflow).

## One-time setup (the maintainer does this)

1. **npm trusted publisher.** The name `ember-pragmatic-dnd` is unclaimed on npm. Trusted publishing
   needs the package to exist, so either publish 0.1.0 once by hand
   (`cd packages/ember-pragmatic-dnd && pnpm build && npm publish --access public`), or create it
   from npmjs.com if your account allows pending trusted publishers. Then on npmjs.com →
   `ember-pragmatic-dnd` → Settings → Trusted publishing: GitHub Actions, repository
   `betocantu93/ember-pragmatic-dnd`, workflow `publish.yml`, environment `release`, permission
   *stage publish*.
2. **GitHub environment.** Repository Settings → Environments → New environment `release` (the job
   declares `environment: release`; it must match the trusted publisher). Optionally require a
   reviewer.
3. **GitHub Pages.** Settings → Pages → Source: GitHub Actions. `docs.yml` deploys on every push to
   `main` at `https://betocantu93.github.io/ember-pragmatic-dnd/`.

## Checks

```sh
pnpm --filter ember-pragmatic-dnd lint:publish   # build + publint
node scripts/check-tree-shaking.mjs              # consumer bundles drop unused exports
pnpm dlx @embroider/try apply ember-lts-5.8 --cwd packages/ember-pragmatic-dnd   # one Ember version locally
```

CI runs QUnit on every scenario in `packages/ember-pragmatic-dnd/.try.mjs`, upstream's vendored
Playwright specs on Chromium, Firefox and WebKit, and builds and smoke-tests the docs.
