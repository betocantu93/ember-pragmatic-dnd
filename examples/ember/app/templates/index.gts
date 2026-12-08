import { examples } from '#app/lib/registry.ts';

<template>
  <main class="examples-index">
    <h1>ember-pragmatic-dnd examples</h1>
    <p>Ports of Pragmatic drag and drop's official examples, one per upstream example.</p>
    <ul>
      {{#each examples as |e|}}
        <li><a href="/examples/{{e.package}}/{{e.example}}">{{e.package}}/{{e.example}}</a></li>
      {{/each}}
    </ul>
  </main>
</template>
