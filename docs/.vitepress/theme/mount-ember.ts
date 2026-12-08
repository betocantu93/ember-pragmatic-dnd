/**
 * The bridge between VitePress (Vue) and Ember: everything that touches Ember at runtime lives here
 * and in the examples, and is only ever loaded in the browser (see EmberDemo.vue).
 *
 * `renderComponent` (public in `@ember/renderer`) renders a component into an element with no
 * Application, router or resolver. Its default owner is `{}`; all demos share one plain-object
 * owner (ember-source caches one renderer per owner). The examples look up no services.
 */
import { renderComponent } from '@ember/renderer';
import '../../../examples/ember/app/ads-tokens.css';
import '../../../examples/ember/app/styles.css';

const owner = {};

export function mount(component: object, into: Element): { destroy(): void } {
  return renderComponent(component, { into, owner });
}
