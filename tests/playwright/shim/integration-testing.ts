/**
 * Stand-in for Atlassian's internal `@af/integration-testing`, which upstream's Playwright specs
 * import. Same exports and the same page API the specs use, nothing more:
 *
 * - `page.visitExample(group, package, example, options)` opens the Ember port of that upstream
 *   example: `/examples/<package>/<example>` (examples/ember/app/examples/<package>/<example>.gts).
 *   Options (feature flags, React modes) are passed as query params; the Ember examples ignore them
 *   (there is no React mode, and the menu behaves the same with and without the top layer flag).
 * - `expect(page).toBeAccessible()` runs axe-core (WCAG 2.x A/AA) on the page.
 * - `fixTest({ browsers, reason })` marks the running test `fixme` on those browsers, as upstream.
 */
import AxeBuilder from '@axe-core/playwright';
import { expect as baseExpect, test as base, type Page } from '@playwright/test';
import { applyKnownFailures } from './known-browser-failures.ts';

export type { Locator, Page } from '@playwright/test';

export const BROWSERS = {
  chromium: 'chromium',
  firefox: 'firefox',
  webkit: 'webkit',
} as const;

type VisitOptions = Record<string, string | number | boolean | undefined>;

declare module '@playwright/test' {
  interface Page {
    visitExample<_Module = unknown>(
      groupId: string,
      packageId: string,
      exampleId: string,
      options?: VisitOptions,
    ): Promise<void>;
  }
}

export const test = base.extend<{ page: Page }>({
  page: async ({ page }, use, testInfo) => {
    applyKnownFailures(testInfo);
    page.visitExample = async (_groupId, packageId, exampleId, options = {}) => {
      const query = new URLSearchParams();
      for (const [key, value] of Object.entries(options)) {
        if (value !== undefined) query.set(key, String(value));
      }
      const search = query.size ? `?${query}` : '';
      await page.goto(`/examples/${packageId}/${exampleId}${search}`);
      // The example is a lazily loaded chunk: wait until it has rendered.
      await page.waitForSelector('[data-example-ready]', { state: 'attached' });
    };
    await use(page);
  },
});

export const expect = baseExpect.extend({
  async toBeAccessible(page: Page) {
    const results = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
      .analyze();
    const violations = results.violations.map(
      (v) => `${v.id} (${v.impact}): ${v.help}\n    ${v.nodes.map((n) => n.target.join(' ')).join('\n    ')}`,
    );
    return {
      pass: violations.length === 0,
      name: 'toBeAccessible',
      message: () =>
        this.isNot
          ? 'expected the page to have accessibility violations'
          : `expected no accessibility violations, found ${violations.length}:\n  ${violations.join('\n  ')}`,
    };
  },
});

export function fixTest({
  browsers,
  reason,
}: {
  jiraIssueId?: string;
  reason: string;
  browsers: Array<(typeof BROWSERS)[keyof typeof BROWSERS]>;
}): void {
  const info = test.info();
  const name = info.project.use.browserName ?? info.project.name;
  test.fixme(browsers.includes(name as (typeof BROWSERS)[keyof typeof BROWSERS]), reason);
}
