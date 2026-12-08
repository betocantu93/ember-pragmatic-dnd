<script setup lang="ts">
import EmberMount from './EmberMount.vue';

defineProps<{
  /** Example as `<package>/<example>`, e.g. "documentation/board" for examples/ember/app/examples/documentation/board.gts. */
  name: string;
  /** Height of the demo box (CSS). Defaults to auto: the example sizes itself. */
  height?: string;
}>();
</script>

<template>
  <div class="ember-demo" :style="{ height: height ?? 'auto' }">
    <ClientOnly>
      <EmberMount :name="name" />
      <template #fallback>
        <div class="ember-demo__placeholder">Loading demo…</div>
      </template>
    </ClientOnly>
  </div>
</template>
