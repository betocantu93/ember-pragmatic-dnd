// core/examples/post-drop-bug-fix-simple.tsx without React or Ember: cards count their
// mouseenter/mouseleave/dragstart/drop events and are swapped on drop by moving their DOM nodes
// (what any keyed list renderer does, React included).
import {
  draggable,
  dropTargetForElements,
  monitorForElements,
} from '@atlaskit/pragmatic-drag-and-drop/adapter/element-adapter';
import { combine } from '@atlaskit/pragmatic-drag-and-drop/utils/combine';

type Counts = Record<'mouseenter' | 'mouseleave' | 'dragstart' | 'drop', number>;
const list = document.querySelector<HTMLElement>('[data-testid="scroll-container"]')!;
const dragCount = document.querySelector<HTMLElement>('[data-testid="drag-count"]')!;
let completed = 0;
let order = Array.from({ length: 30 }, (_, i) => `card-${i}`);
const elements = new Map<string, HTMLElement>();

for (const id of order) {
  const counts: Counts = { mouseenter: 0, mouseleave: 0, dragstart: 0, drop: 0 };
  const el = document.createElement('div');
  el.className = 'pdbf-card';
  el.dataset['testid'] = id;
  const label = document.createElement('small');
  const render = () =>
    (label.textContent = Object.entries(counts).map(([k, v]) => `${k}:${v}`).join(' '));
  el.append(id, ' ', label);
  render();
  const bump = (key: keyof Counts) => () => {
    counts[key]++;
    render();
  };
  el.addEventListener('mouseenter', bump('mouseenter'));
  el.addEventListener('mouseleave', bump('mouseleave'));
  combine(
    draggable({ element: el, getInitialData: () => ({ cardId: id }), onDragStart: bump('dragstart') }),
    dropTargetForElements({ element: el, getData: () => ({ cardId: id }), onDrop: bump('drop') }),
  );
  elements.set(id, el);
  list.append(el);
}

monitorForElements({
  onDrop({ source, location }) {
    const destination = location.current.dropTargets[0];
    if (!destination) return;
    const a = order.indexOf(source.data['cardId'] as string);
    const b = order.indexOf(destination.data['cardId'] as string);
    const next = [...order];
    next[a] = order[b]!;
    next[b] = order[a]!;
    order = next;
    // keyed reorder: move nodes into the new order
    for (const id of order) list.append(elements.get(id)!);
    dragCount.textContent = `Drags completed: ${++completed}`;
  },
});
