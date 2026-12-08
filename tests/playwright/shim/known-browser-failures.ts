/**
 * Upstream specs that fail on one browser for reasons outside the Ember layer, with the evidence.
 * The shim's `test` applies these by title: `fail` marks the test expected-to-fail (CI turns red
 * if it starts passing, so the entry gets removed), `fixme` skips a flaky one.
 *
 * Evidence: tests/playwright/ember/controls/ runs the same steps against plain-DOM pages that call
 * upstream's functions directly (no Ember, no ember-pragmatic-dnd). On Firefox in CI the controls
 * fail the same way (run 48152992788): the cause is Firefox + Playwright's drag emulation.
 */
export type KnownFailure = {
  title: string;
  browser: 'chromium' | 'firefox' | 'webkit';
  mode: 'fail' | 'fixme';
  reason: string;
};

export const knownBrowserFailures: KnownFailure[] = [
  {
    title: 'should scroll a scrollable element forwards',
    browser: 'firefox',
    mode: 'fail',
    reason:
      "Playwright's Firefox fires no further drag events while the pointer rests, so auto-scroll never ticks; the no-Ember control fails identically",
  },
  {
    title: 'no "mouseenter" on incorrect elements after a drag',
    browser: 'firefox',
    mode: 'fixme',
    reason:
      'flaky on Firefox: extra mouseenter after the drop, also on the no-Ember control; passed and failed across CI runs',
  },
];

export function applyKnownFailures(info: {
  title: string;
  project: { name: string; use: { browserName?: string } };
  fail(condition: boolean, description?: string): void;
  fixme(condition: boolean, description?: string): void;
}): void {
  const browser = info.project.use.browserName ?? info.project.name;
  for (const known of knownBrowserFailures) {
    if (known.title !== info.title || known.browser !== browser) continue;
    info[known.mode](true, known.reason);
  }
}
