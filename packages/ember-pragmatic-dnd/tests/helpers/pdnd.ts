/**
 * Test helpers for the ported upstream specs (core `__tests__/unit/_util.ts`), adapted from
 * jest + jsdom + `@testing-library/dom` + `raf-stub` to QUnit in a real browser:
 *
 * - `fireEvent.<name>(target, init)`: dispatches a real `DragEvent`/`MouseEvent`. `pageX`/`pageY`
 *   are not constructor options in browsers (they derive from `clientX` + scroll), so they are
 *   defined on the event when given, as jsdom would carry them through.
 * - `requestAnimationFrame.step()` becomes `raf.step()`: `setupPdnd(hooks)` swaps
 *   `window.requestAnimationFrame` for a queue for the duration of each test.
 * - `jest.fn()` becomes `spy()`, `expect.any(Function)` becomes `anyFunction`, and
 *   `assert.matches(actual, expected)` compares with those sentinels allowed.
 */
import QUnit from 'qunit';
import { tracked } from '@glimmer/tracking';
import { modifier } from 'ember-modifier';
import { destroy } from '@ember/destroyable';
import type {
  CleanupFn,
  DragLocation,
  DragLocationHistory,
  DropTargetRecord,
  Input,
} from '@atlaskit/pragmatic-drag-and-drop/types';

// ---------------------------------------------------------------------------------------------
// requestAnimationFrame stub (raf-stub's `requestAnimationFrame.step()`)
// ---------------------------------------------------------------------------------------------

type FrameCallback = (time: number) => void;

let queue = new Map<number, FrameCallback>();
let nextId = 1;
const realRaf = window.requestAnimationFrame.bind(window);
const realCaf = window.cancelAnimationFrame.bind(window);

export const raf = {
  /** Runs every callback queued before this call (one frame). */
  step(): void {
    const current = queue;
    queue = new Map();
    const now = performance.now();
    current.forEach((cb) => cb(now));
  },
  /** Runs frames until nothing is queued (bounded). */
  flush(): void {
    for (let i = 0; i < 100 && queue.size; i++) raf.step();
  },
  get size(): number {
    return queue.size;
  },
};

function install(): void {
  queue = new Map();
  window.requestAnimationFrame = (cb: FrameCallback) => {
    const id = nextId++;
    queue.set(id, cb);
    return id;
  };
  window.cancelAnimationFrame = (id: number) => {
    queue.delete(id);
  };
}

function uninstall(): void {
  queue = new Map();
  window.requestAnimationFrame = realRaf;
  window.cancelAnimationFrame = realCaf;
}

/**
 * Per-test setup for the ported specs: stubbed rAF, and upstream's `afterEach(reset)` (end any
 * pending drag, clear the post-drop fix) after each test.
 */
export function setupPdnd(hooks: NestedHooks): void {
  hooks.beforeEach(() => install());
  hooks.afterEach(() => {
    // upstream's per-test `cleanup()` for monitors registered with `testOwner()`
    owners.splice(0).forEach((o) => destroy(o));
    reset();
    uninstall();
  });
}

// ---------------------------------------------------------------------------------------------
// Events (`@testing-library/dom`'s `fireEvent`)
// ---------------------------------------------------------------------------------------------

type EventInit = Partial<Input> & {
  relatedTarget?: EventTarget | null;
  dataTransfer?: DataTransfer;
};

function withPage(event: Event, init: EventInit): Event {
  for (const key of ['pageX', 'pageY'] as const) {
    if (init[key] !== undefined) {
      Object.defineProperty(event, key, {
        value: init[key],
        configurable: true,
      });
    }
  }
  return event;
}

function dispatchDrag(
  type: string,
  target: EventTarget,
  init: EventInit = {},
): boolean {
  const { pageX: _x, pageY: _y, ...rest } = init;
  void _x;
  void _y;
  const event = new DragEvent(type, {
    bubbles: true,
    cancelable: true,
    composed: true,
    dataTransfer: init.dataTransfer ?? new DataTransfer(),
    ...rest,
  });
  return target.dispatchEvent(withPage(event, init));
}

function dispatchMouse(
  type: string,
  target: EventTarget,
  init: EventInit = {},
): boolean {
  const { pageX: _x, pageY: _y, ...rest } = init;
  void _x;
  void _y;
  const event = new MouseEvent(type, {
    bubbles: true,
    cancelable: true,
    composed: true,
    ...rest,
  });
  return target.dispatchEvent(withPage(event, init));
}

export const fireEvent = {
  dragStart: (t: EventTarget, init?: EventInit) =>
    dispatchDrag('dragstart', t, init),
  drag: (t: EventTarget, init?: EventInit) => dispatchDrag('drag', t, init),
  dragEnter: (t: EventTarget, init?: EventInit) =>
    dispatchDrag('dragenter', t, init),
  dragOver: (t: EventTarget, init?: EventInit) =>
    dispatchDrag('dragover', t, init),
  dragLeave: (t: EventTarget, init?: EventInit) =>
    dispatchDrag('dragleave', t, init),
  drop: (t: EventTarget, init?: EventInit) => dispatchDrag('drop', t, init),
  dragEnd: (t: EventTarget, init?: EventInit) =>
    dispatchDrag('dragend', t, init),
  pointerMove: (t: EventTarget, init?: EventInit) =>
    dispatchMouse('pointermove', t, init),
  pointerDown: (t: EventTarget, init?: EventInit) =>
    dispatchMouse('pointerdown', t, init),
  pointerUp: (t: EventTarget, init?: EventInit) =>
    dispatchMouse('pointerup', t, init),
};

// ---------------------------------------------------------------------------------------------
// `_util.ts`, ported
// ---------------------------------------------------------------------------------------------

export function getDefaultInput(overrides: Partial<Input> = {}): Input {
  const defaults: Input = {
    // user input
    altKey: false,
    button: 0,
    buttons: 0,
    ctrlKey: false,
    metaKey: false,
    shiftKey: false,
    // coordinates
    clientX: 0,
    clientY: 0,
    pageX: 0,
    pageY: 0,
  };
  return { ...defaults, ...overrides };
}

export function appendToBody(...elements: Element[]): CleanupFn {
  elements.forEach((element) => document.body.appendChild(element));
  return function removeFromBody() {
    elements.forEach((element) => element.remove());
  };
}

export function getEmptyHistory(
  input: Input = getDefaultInput(),
): DragLocationHistory {
  const noWhere: DragLocation = { input, dropTargets: [] };
  return {
    initial: noWhere,
    previous: { dropTargets: noWhere.dropTargets },
    current: noWhere,
  };
}

export function getInitialHistory(
  dropTargets: DropTargetRecord[],
  input: Input = getDefaultInput(),
): DragLocationHistory {
  const location: DragLocation = { input, dropTargets };
  return {
    initial: location,
    current: location,
    previous: { dropTargets: [] },
  };
}

export function setBoundingClientRect(el: Element, rect: DOMRect): CleanupFn {
  // eslint-disable-next-line @typescript-eslint/unbound-method -- restored on the same element
  const original = el.getBoundingClientRect;
  el.getBoundingClientRect = () => rect;
  return () => {
    el.getBoundingClientRect = original;
  };
}

export function getRect(box: {
  top: number;
  bottom: number;
  left: number;
  right: number;
}): DOMRect {
  return {
    top: box.top,
    right: box.right,
    bottom: box.bottom,
    left: box.left,
    height: box.bottom - box.top,
    width: box.right - box.left,
    x: box.left,
    y: box.top,
    toJSON() {
      return JSON.stringify(this);
    },
  };
}

export function getBubbleOrderedPath(path: Element[]): Element[] {
  const last = path[path.length - 1];
  if (!last) return path;
  if (!last.parentElement) return path;
  return getBubbleOrderedPath([...path, last.parentElement]);
}

export function setElementFromPointWithPath(path: Element[]): CleanupFn {
  const originalElementFromPoint = document.elementFromPoint.bind(document);
  const originalElementsFromPoint = document.elementsFromPoint.bind(document);
  document.elementsFromPoint = () => path;
  document.elementFromPoint = () => path[0] ?? null;
  return () => {
    document.elementFromPoint = originalElementFromPoint;
    document.elementsFromPoint = originalElementsFromPoint;
  };
}

export function setElementFromPoint(element: Element | null): CleanupFn {
  const path = element ? getBubbleOrderedPath([element]) : [];
  return setElementFromPointWithPath(path);
}

/** @example const [A, B, C] = getElements('div'); */
export function getElements<TagName extends keyof HTMLElementTagNameMap>(
  tagName: TagName,
): Iterable<HTMLElementTagNameMap[TagName]> {
  const iterator = {
    next() {
      return { done: false as const, value: document.createElement(tagName) };
    },
    [Symbol.iterator]() {
      return iterator;
    },
  };
  return iterator;
}

function withDefaults(input?: Partial<Input>): Input {
  return { ...getDefaultInput(), ...input };
}

export const userEvent = {
  lift(target: Element, input?: Partial<Input>): void {
    fireEvent.dragStart(target, withDefaults(input));
    // after an animation frame we fire `onDragStart`
    raf.step();
  },
  drop(target: Element, input?: Partial<Input>): void {
    fireEvent.drop(target, withDefaults(input));
  },
  cancel(target: Element = document.body, input?: Partial<Input>): void {
    const value = withDefaults(input);
    // A "cancel" (drop on nothing, or pressing "Escape") will
    // cause a "dragleave" and then a "dragend"
    fireEvent.dragLeave(target, value);
    fireEvent.dragEnd(target, value);
  },
  leaveWindow(): void {
    fireEvent.dragLeave(document.documentElement, { relatedTarget: null });
  },
  rougePointerMoves(): void {
    // first 20 are ignored due to firefox issue
    // 21st pointermove will cancel a drag
    for (let i = 0; i < 21; i++) fireEvent.pointerMove(document.body);
  },
};

type SimpleItem = { data: string; type: string } | File;

export function addItemsToEvent({
  event,
  items,
}: {
  event: DragEvent;
  items: SimpleItem[];
}): void {
  for (const item of items) {
    if (item instanceof File) {
      event.dataTransfer?.items.add(item);
      continue;
    }
    event.dataTransfer?.items.add(item.data, item.type);
  }
}

export const nativeDrag = {
  startExternal({
    items,
    target = document.body,
  }: {
    items: SimpleItem[];
    target?: Element;
  }): void {
    const event = new DragEvent('dragenter', {
      cancelable: true,
      bubbles: true,
      dataTransfer: new DataTransfer(),
    });
    addItemsToEvent({ event, items });
    target.dispatchEvent(event);
    raf.step();
  },
  startTextSelectionDrag({
    element = document.body,
  }: {
    element?: Element;
  }): void {
    const text = getFirstTextNode(element);
    const event = new DragEvent('dragstart', {
      cancelable: true,
      bubbles: true,
      dataTransfer: new DataTransfer(),
    });
    addItemsToEvent({
      event,
      items: [
        { type: 'text/plain', data: element.textContent ?? '' },
        { type: 'text/html', data: element.outerHTML ?? '' },
      ],
    });
    text.dispatchEvent(event);
    raf.step();
  },
  drop({
    items = [],
    target = document.body,
  }: {
    items?: SimpleItem[];
    target?: Element;
  }): DragEvent {
    const event = new DragEvent('drop', {
      cancelable: true,
      bubbles: true,
      dataTransfer: new DataTransfer(),
    });
    addItemsToEvent({ event, items });
    target.dispatchEvent(event);
    return event;
  },
};

export function getFirstTextNode(element: Element): Text {
  const walker = document.createTreeWalker(element, NodeFilter.SHOW_TEXT);
  const first = walker.firstChild();
  if (!first || first.nodeType !== Node.TEXT_NODE) {
    throw new Error('element contained no text nodes');
  }
  return first as Text;
}

/** Cleanup function to unbind all event listeners */
export function reset(): void {
  // cleanup any pending drags
  fireEvent.dragEnd(window);
  // Cleaning up post-drop fix
  fireEvent.pointerMove(window);
}

// ---------------------------------------------------------------------------------------------
// jest.fn() / expect.any()
// ---------------------------------------------------------------------------------------------

export interface Spy<Args extends unknown[] = never[], Return = unknown> {
  (...args: Args): Return;
  calls: Args[];
  readonly callCount: number;
  readonly called: boolean;
  lastCall: Args | undefined;
  reset(): void;
}

// eslint-disable-next-line @typescript-eslint/no-explicit-any
export function spy<Args extends any[] = any[], Return = any>(
  impl?: (...args: Args) => Return,
): Spy<Args, Return> {
  const fn = ((...args: Args) => {
    fn.calls.push(args);
    return impl?.(...args) as Return;
  }) as Spy<Args, Return>;
  fn.calls = [];
  Object.defineProperties(fn, {
    callCount: { get: () => fn.calls.length },
    called: { get: () => fn.calls.length > 0 },
    lastCall: { get: () => fn.calls[fn.calls.length - 1] },
  });
  fn.reset = () => {
    fn.calls = [];
  };
  return fn;
}

const ANY = Symbol('any');
type AnyMatcher = { [ANY]: (value: unknown) => boolean; toString(): string };

/** `expect.any(Function)` */
export const anyFunction: AnyMatcher = {
  [ANY]: (value) => typeof value === 'function',
  toString: () => 'any(Function)',
};

/** `expect.any(Object)`-style matcher for anything not null/undefined. */
export const anything: AnyMatcher = {
  [ANY]: (value) => value !== undefined && value !== null,
  toString: () => 'anything',
};

function isMatcher(value: unknown): value is AnyMatcher {
  return typeof value === 'object' && value !== null && ANY in value;
}

/**
 * Replaces matcher sentinels in `expected` with the actual values they accept, so the result can be
 * compared with `assert.deepEqual(actual, normalize(actual, expected))`.
 */
export function normalize(actual: unknown, expected: unknown): unknown {
  if (isMatcher(expected)) return expected[ANY](actual) ? actual : expected;
  if (Array.isArray(expected)) {
    return expected.map((e, i) =>
      normalize(Array.isArray(actual) ? actual[i] : undefined, e),
    );
  }
  if (
    expected &&
    typeof expected === 'object' &&
    !(expected instanceof Element) &&
    !(expected instanceof Node) &&
    Object.getPrototypeOf(expected) === Object.prototype
  ) {
    const out: Record<string | symbol, unknown> = {};
    const a = (actual ?? {}) as Record<string | symbol, unknown>;
    for (const key of Reflect.ownKeys(expected)) {
      out[key] = normalize(
        a[key],
        (expected as Record<string | symbol, unknown>)[key],
      );
    }
    return out;
  }
  return expected;
}

/** `expect(fn).toHaveBeenCalledWith(...expected)` (any call matches). */
export function calledWith(
  assert: Assert,
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  fn: Spy<any[], any>,
  ...expected: unknown[]
): void {
  const match = fn.calls.find((call) =>
    QUnit.equiv(call, normalize(call, expected)),
  );
  if (match) {
    assert.true(true, 'called with the expected arguments');
  } else {
    const last = fn.calls[fn.calls.length - 1];
    assert.deepEqual(
      last,
      normalize(last, expected),
      'called with the expected arguments',
    );
  }
}

/** `expect(fn).toHaveBeenCalledTimes(n)` */
export function calledTimes(
  assert: Assert,
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  fn: Spy<any[], any>,
  times: number,
): void {
  assert.strictEqual(fn.callCount, times, `called ${times} time(s)`);
}

/** `expect(actual).toEqual(expected)` with matcher sentinels. */
export function equal(
  assert: Assert,
  actual: unknown,
  expected: unknown,
  message?: string,
): void {
  assert.deepEqual(actual, normalize(actual, expected), message);
}

// ---------------------------------------------------------------------------------------------
// Ember helpers for the ports
// ---------------------------------------------------------------------------------------------

/** The rendered element with `data-test="<name>"`. */
export function byTest(name: string): HTMLElement {
  const found = document.querySelector(`[data-test="${name}"]`);
  if (!found) throw new Error(`no element with data-test="${name}"`);
  return found as HTMLElement;
}

/**
 * An element reference for args that take an element rendered in the same template (upstream's
 * `dragHandle`): `{{ref handle}}` on the element, `dragHandle=handle.current` on the draggable.
 * Element modifiers install innermost first, so a ref on a child is set before the parent's
 * `{{draggable}}` installs.
 */
export class Ref<T extends Element = HTMLElement> {
  @tracked current: T | null = null;
}

export const ref = modifier<{
  Element: Element;
  Args: { Positional: [Ref<Element>] };
}>((element, [target]) => {
  target.current = element;
});

/**
 * `jest.spyOn(object, key)`: replaces `object[key]` with a spy (calling `impl`, or the original
 * when `callThrough`). Returns the spy and a restore function.
 */
export function spyOn<T extends object, K extends keyof T>(
  object: T,
  key: K,
  impl?: (...args: never[]) => unknown,
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
): { spy: Spy<any[], any>; restore: () => void } {
  const original = object[key];
  const s = spy(impl as never);
  object[key] = s as never;
  return {
    spy: s,
    restore: () => {
      object[key] = original;
    },
  };
}

const owners: object[] = [];

/**
 * A destroyable owner for `monitorForElements(owner, args)` and friends, destroyed after the test
 * (where upstream calls the monitor's cleanup at the end of a test). Destroy it earlier with
 * `destroy(owner)` from `@ember/destroyable` where upstream cleans up mid-test.
 */
export function testOwner(): object {
  const o = {};
  owners.push(o);
  return o;
}

/**
 * `new DragEvent(type, { bubbles: true, cancelable: true })` with a `dataTransfer`: jsdom's
 * polyfill creates one for events constructed without it, real browsers do not (and upstream
 * ignores a "dragstart" without one).
 */
export function dragEvent(type: string, init: DragEventInit = {}): DragEvent {
  return new DragEvent(type, {
    bubbles: true,
    cancelable: true,
    dataTransfer: recordingDataTransfer(),
    ...init,
  });
}

/**
 * A `DataTransfer` whose `dropEffect` keeps what is written to it. Chrome ignores writes to
 * `dropEffect` on a script-constructed `DataTransfer` (outside of a real drag operation it always
 * reads `"none"`); jsdom's polyfill, which upstream's specs run against, keeps them.
 */
export function recordingDataTransfer(): DataTransfer {
  const dataTransfer = new DataTransfer();
  let dropEffect: DataTransfer['dropEffect'] = 'none';
  Object.defineProperty(dataTransfer, 'dropEffect', {
    configurable: true,
    get: () => dropEffect,
    set: (value: DataTransfer['dropEffect']) => {
      if (['none', 'copy', 'link', 'move'].includes(value)) dropEffect = value;
    },
  });
  return dataTransfer;
}
