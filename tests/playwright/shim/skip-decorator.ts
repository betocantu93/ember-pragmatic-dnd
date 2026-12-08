/**
 * Stand-in for Atlassian's internal `@atlassian/a11y-playwright-testing/skip-decorator`. Upstream
 * runs an automatic axe check after every test; `skipAutoA11y()` opts a test out. The shim runs no
 * automatic check, so this is a no-op (explicit `toBeAccessible()` assertions still run).
 */
export function skipAutoA11y(..._args: unknown[]): void {}
