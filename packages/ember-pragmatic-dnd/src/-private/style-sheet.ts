/**
 * Inserts a `<style>` into `document.head` the first time a component needs it, so components
 * with `:hover`/`:focus-visible` rules (which inline styles cannot express) work without the app
 * importing a stylesheet. Runs from a component, never at module evaluation: modules stay
 * side-effect free. No-op without a DOM (e.g. FastBoot).
 */
const inserted = new Set<string>();

export function ensureStyleSheet(id: string, css: string): void {
  if (inserted.has(id) || typeof document === 'undefined') return;
  inserted.add(id);
  if (document.querySelector(`style[data-ember-pragmatic-dnd="${id}"]`)) return;
  const style = document.createElement('style');
  style.setAttribute('data-ember-pragmatic-dnd', id);
  style.textContent = css;
  document.head.appendChild(style);
}
