/**
 * Upstream specs that fail on one browser for reasons outside the Ember layer, with the evidence.
 * The shim's `test` applies these by file and title: `fail` marks the test expected-to-fail (CI
 * turns red if it starts passing, so the entry gets removed), `fixme` skips it (flaky, or hangs).
 * The no-Ember controls in ../ember/controls/ match their entries by title alone.
 *
 * Evidence: tests/playwright/ember/controls/ runs the same steps against plain-DOM pages that call
 * upstream's functions directly (no Ember, no ember-pragmatic-dnd). On Firefox in CI the controls
 * fail the same way (run 48152992788): the cause is Firefox + Playwright's drag emulation.
 */
export type KnownFailure = {
  /** Ends of the spec file path: titles alone are not unique across upstream specs. */
  file: string;
  title: string;
  browser: 'chromium' | 'firefox' | 'webkit';
  mode: 'fail' | 'fixme';
  reason: string;
};

export const knownBrowserFailures: KnownFailure[] = [
  {
    file: 'auto-scroll/__tests__/playwright/over-element-smoke-test.spec.tsx',
    title: 'should scroll a scrollable element forwards',
    browser: 'firefox',
    // `fixme`, not `fail`: the test times out, and Playwright counts a timeout as unexpected
    mode: 'fixme',
    reason:
      "Playwright's Firefox fires no further drag events while the pointer rests, so auto-scroll never ticks; the no-Ember control fails identically",
  },
  {
    file: 'core/__tests__/playwright/honey-pot.spec.ts',
    title: 'no "mouseenter" on incorrect elements after a drag',
    browser: 'firefox',
    mode: 'fixme',
    reason:
      'flaky on Firefox: extra mouseenter after the drop, also on the no-Ember control; passed and failed across CI runs',
  },
];

export function applyKnownFailures(info: {
  file: string;
  title: string;
  project: { name: string; use: { browserName?: string } };
  fail(condition: boolean, description?: string): void;
  fixme(condition: boolean, description?: string): void;
}): void {
  const browser = info.project.use.browserName ?? info.project.name;
  for (const known of knownBrowserFailures) {
    const control = info.file.includes('/ember/controls/');
    if (known.title !== info.title || known.browser !== browser) continue;
    if (!control && !info.file.replace(/\\/g, '/').endsWith(known.file)) continue;
    info[known.mode](true, known.reason);
  }
}
