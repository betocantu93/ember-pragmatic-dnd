import type { TOC } from '@ember/component/template-only';

const Example: TOC<{ Args: { model: { component?: object; missing?: string } } }> = <template>
  {{#if @model.component}}
    {{#let @model.component as |Component|}}
      {{! data-example-ready: the shim's visitExample() waits for it (tests/playwright/shim) }}
      <div data-example-ready style="display: contents">
        {{! @glint-expect-error: dynamic component from the registry }}
        <Component />
      </div>
    {{/let}}
  {{else}}
    <p>404: no example named "{{@model.missing}}".</p>
  {{/if}}
</template>;

export default Example;
