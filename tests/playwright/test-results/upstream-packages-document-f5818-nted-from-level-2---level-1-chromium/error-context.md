# Instructions

- Following Playwright test failed.
- Explain why, be concise, respect Playwright best practices.
- Provide a snippet of code with the fix, if possible.

# Test info

- Name: upstream/packages/documentation/__tests__/playwright/tree.spec.ts >> tree-legacy >> should allow a tree item to be reparented from level 2 -> level 1
- Location: upstream/packages/documentation/__tests__/playwright/tree.spec.ts:103:3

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
- generic [ref=f4e4]:
  - generic [ref=f4e5] [cursor=pointer]:
    - button "Item 1 (expanded)" [expanded] [ref=f4e6]:
      - generic [ref=f4e7]:
        - generic [ref=f4e9]: Item 1
        - code [ref=f4e10]: (expanded)
    - button [ref=f4e11]:
      - img "Actions" [ref=f4e13]
  - generic [ref=f4e14]:
    - generic [ref=f4e15] [cursor=pointer]:
      - button "Item 1.1 (expanded)" [expanded] [ref=f4e16]:
        - generic [ref=f4e17]:
          - generic [ref=f4e19]: Item 1.1
          - code [ref=f4e20]: (expanded)
      - button [ref=f4e21]:
        - img "Actions" [ref=f4e23]
    - generic [ref=f4e24]:
      - generic [ref=f4e25] [cursor=pointer]:
        - button "Item 1.1.1 (standard)" [ref=f4e26]:
          - generic [ref=f4e27]:
            - generic [ref=f4e30]: Item 1.1.1
            - code [ref=f4e31]: (standard)
        - button [ref=f4e32]:
          - img "Actions" [ref=f4e34]
      - generic [ref=f4e35] [cursor=pointer]:
        - button "Item 1.1.2 Draft (last-in-group)" [ref=f4e36]:
          - generic [ref=f4e37]:
            - generic [ref=f4e40]: Item 1.1.2
            - generic [ref=f4e41]:
              - code [ref=f4e42]: Draft
              - code [ref=f4e43]: (last-in-group)
        - button [ref=f4e44]:
          - img "Actions" [ref=f4e46]
    - generic [ref=f4e47] [cursor=pointer]:
      - button "Item 1.2 (last-in-group)" [ref=f4e48]:
        - generic [ref=f4e49]:
          - generic [ref=f4e52]: Item 1.2
          - code [ref=f4e53]: (last-in-group)
      - button [ref=f4e54]:
        - img "Actions" [ref=f4e56]
  - generic [ref=f4e57] [cursor=pointer]:
    - button "Item 2 (expanded)" [expanded] [ref=f4e58]:
      - generic [ref=f4e59]:
        - generic [ref=f4e61]: Item 2
        - code [ref=f4e62]: (expanded)
    - button [ref=f4e63]:
      - img "Actions" [ref=f4e65]
  - generic [ref=f4e66]:
    - generic [ref=f4e67] [cursor=pointer]:
      - button "Item 2.1 (expanded)" [expanded] [ref=f4e68]:
        - generic [ref=f4e69]:
          - generic [ref=f4e71]: Item 2.1
          - code [ref=f4e72]: (expanded)
      - button [ref=f4e73]:
        - img "Actions" [ref=f4e75]
    - generic [ref=f4e76]:
      - generic [ref=f4e77] [cursor=pointer]:
        - button "Item 2.1.1 (standard)" [ref=f4e78]:
          - generic [ref=f4e79]:
            - generic [ref=f4e82]: Item 2.1.1
            - code [ref=f4e83]: (standard)
        - button [ref=f4e84]:
          - img "Actions" [ref=f4e86]
      - generic [ref=f4e87] [cursor=pointer]:
        - button "Item 2.1.2 (last-in-group)" [ref=f4e88]:
          - generic [ref=f4e89]:
            - generic [ref=f4e92]: Item 2.1.2
            - code [ref=f4e93]: (last-in-group)
        - button [ref=f4e94]:
          - img "Actions" [ref=f4e96]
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