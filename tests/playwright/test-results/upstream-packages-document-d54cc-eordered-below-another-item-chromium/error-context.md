# Instructions

- Following Playwright test failed.
- Explain why, be concise, respect Playwright best practices.
- Provide a snippet of code with the fix, if possible.

# Test info

- Name: upstream/packages/documentation/__tests__/playwright/tree.spec.ts >> tree-legacy >> should allow a tree item to be reordered below another item
- Location: upstream/packages/documentation/__tests__/playwright/tree.spec.ts:61:3

# Error details

```
Test timeout of 30000ms exceeded while running "beforeEach" hook.
```

```
Error: page.waitForSelector: Test timeout of 30000ms exceeded.
Call log:
  - waiting for locator('[data-example-ready]')
    - waiting for "http://localhost:4311/examples/documentation/tree-legacy" navigation to finish...
    - navigated to "http://localhost:4311/examples/documentation/tree-legacy"

```

# Page snapshot

```yaml
- paragraph [ref=f2e2]: "404: no example named \"documentation/tree-legacy\"."
```

# Test source

```ts
  1  | /**
  2  |  * Stand-in for Atlassian's internal `@af/integration-testing`, which upstream's Playwright specs
  3  |  * import. Same exports and the same page API the specs use, nothing more:
  4  |  *
  5  |  * - `page.visitExample(group, package, example, options)` opens the Ember port of that upstream
  6  |  *   example: `/examples/<package>/<example>` (examples/ember/app/examples/<package>/<example>.gts).
  7  |  *   Options (feature flags, React modes) are passed as query params; the Ember examples ignore them
  8  |  *   (there is no React mode, and the menu behaves the same with and without the top layer flag).
  9  |  * - `expect(page).toBeAccessible()` runs axe-core (WCAG 2.x A/AA) on the page.
  10 |  * - `fixTest({ browsers, reason })` marks the running test `fixme` on those browsers, as upstream.
  11 |  */
  12 | import AxeBuilder from '@axe-core/playwright';
  13 | import { expect as baseExpect, test as base, type Page } from '@playwright/test';
  14 | 
  15 | export type { Locator, Page } from '@playwright/test';
  16 | 
  17 | export const BROWSERS = {
  18 |   chromium: 'chromium',
  19 |   firefox: 'firefox',
  20 |   webkit: 'webkit',
  21 | } as const;
  22 | 
  23 | type VisitOptions = Record<string, string | number | boolean | undefined>;
  24 | 
  25 | declare module '@playwright/test' {
  26 |   interface Page {
  27 |     visitExample<_Module = unknown>(
  28 |       groupId: string,
  29 |       packageId: string,
  30 |       exampleId: string,
  31 |       options?: VisitOptions,
  32 |     ): Promise<void>;
  33 |   }
  34 | }
  35 | 
  36 | export const test = base.extend<{ page: Page }>({
  37 |   page: async ({ page }, use) => {
  38 |     page.visitExample = async (_groupId, packageId, exampleId, options = {}) => {
  39 |       const query = new URLSearchParams();
  40 |       for (const [key, value] of Object.entries(options)) {
  41 |         if (value !== undefined) query.set(key, String(value));
  42 |       }
  43 |       const search = query.size ? `?${query}` : '';
  44 |       await page.goto(`/examples/${packageId}/${exampleId}${search}`);
  45 |       // The example is a lazily loaded chunk: wait until it has rendered.
> 46 |       await page.waitForSelector('[data-example-ready]', { state: 'attached' });
     |                  ^ Error: page.waitForSelector: Test timeout of 30000ms exceeded.
  47 |     };
  48 |     await use(page);
  49 |   },
  50 | });
  51 | 
  52 | export const expect = baseExpect.extend({
  53 |   async toBeAccessible(page: Page) {
  54 |     const results = await new AxeBuilder({ page })
  55 |       .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
  56 |       .analyze();
  57 |     const violations = results.violations.map(
  58 |       (v) => `${v.id} (${v.impact}): ${v.help}\n    ${v.nodes.map((n) => n.target.join(' ')).join('\n    ')}`,
  59 |     );
  60 |     return {
  61 |       pass: violations.length === 0,
  62 |       name: 'toBeAccessible',
  63 |       message: () =>
  64 |         this.isNot
  65 |           ? 'expected the page to have accessibility violations'
  66 |           : `expected no accessibility violations, found ${violations.length}:\n  ${violations.join('\n  ')}`,
  67 |     };
  68 |   },
  69 | });
  70 | 
  71 | export function fixTest({
  72 |   browsers,
  73 |   reason,
  74 | }: {
  75 |   jiraIssueId?: string;
  76 |   reason: string;
  77 |   browsers: Array<(typeof BROWSERS)[keyof typeof BROWSERS]>;
  78 | }): void {
  79 |   const info = test.info();
  80 |   const name = info.project.use.browserName ?? info.project.name;
  81 |   test.fixme(browsers.includes(name as (typeof BROWSERS)[keyof typeof BROWSERS]), reason);
  82 | }
  83 | 
```