import { defineConfig } from 'vitepress';
import type { Plugin } from 'vite';
import { ember, extensions } from '@embroider/vite';
import { babel } from '@rollup/plugin-babel';

// GitHub Pages serves the site from /ember-pragmatic-dnd/; local dev and preview use /.
const base = process.env.DOCS_BASE ?? '/';
/** Absolute URL of the deployed site, for social cards (og:image must be absolute). */
const siteUrl = 'https://betocantu93.github.io/ember-pragmatic-dnd/';
const title = 'ember-pragmatic-dnd';
const description =
  "Pragmatic drag and drop for Ember: Atlassian's fast, framework-agnostic drag and drop, with modifiers, tracked drag state and drop indicators.";

/**
 * Vue owns `.md`/`.vue`; Ember compiles `.gjs`/`.gts` (the demos: examples/ember/app/examples) and
 * the addon's dist through `@embroider/vite` and the Babel chain in `docs/babel.config.cjs`. Babel
 * skips VitePress, Vue and Markdown modules.
 *
 * Do not add `@glimmer/tracking` to docs/package.json: declared, the demos' imports resolve to the
 * npm package (with its own `@glimmer/validator`) instead of ember-source's, and `@tracked` stops
 * re-rendering. Undeclared, Embroider resolves it to ember-source (lesson from ember-flow).
 */
const notEmber = [
  /\.vue($|\?)/,
  /\.md($|\?)/,
  /[\\/]node_modules[\\/](\.pnpm[\\/][^\\/]+[\\/]node_modules[\\/])?(vitepress|vue|@vue|@vueuse|shiki|@shikijs|@docsearch|minisearch|mark\.js|focus-trap|tabbable)[\\/]/,
];

/** VitePress links the first CSS asset as the site stylesheet: drop Embroider's empty vendor.css. */
function dropEmbroiderVirtualAssets(): Plugin {
  return {
    name: 'docs:drop-embroider-virtual-assets',
    enforce: 'post',
    generateBundle(_options, bundle) {
      for (const [fileName, output] of Object.entries(bundle)) {
        if (output.type === 'asset' && /(^|\/)embroider-virtual-/.test(fileName)) delete bundle[fileName];
      }
    },
  };
}

export default defineConfig({
  title,
  description,
  base,
  cleanUrls: true,
  lastUpdated: false,
  head: [
    ['link', { rel: 'icon', href: `${base}favicon.svg`, type: 'image/svg+xml' }],
    ['meta', { name: 'theme-color', content: '#1868db' }],
    ['meta', { property: 'og:type', content: 'website' }],
    ['meta', { property: 'og:site_name', content: title }],
    ['meta', { property: 'og:title', content: 'ember-pragmatic-dnd: Pragmatic drag and drop for Ember' }],
    ['meta', { property: 'og:description', content: description }],
    ['meta', { property: 'og:url', content: siteUrl }],
    ['meta', { property: 'og:image', content: `${siteUrl}og.png` }],
    ['meta', { property: 'og:image:width', content: '1200' }],
    ['meta', { property: 'og:image:height', content: '630' }],
    ['meta', { name: 'twitter:card', content: 'summary_large_image' }],
    ['meta', { name: 'twitter:title', content: 'ember-pragmatic-dnd: Pragmatic drag and drop for Ember' }],
    ['meta', { name: 'twitter:description', content: description }],
    ['meta', { name: 'twitter:image', content: `${siteUrl}og.png` }],
  ],

  markdown: {
    config(md) {
      // `{{` in inline code would be parsed by Vue: render inline code with v-pre.
      const code = md.renderer.rules.code_inline!;
      md.renderer.rules.code_inline = (tokens, idx, options, env, self) =>
        code(tokens, idx, options, env, self).replace(/^<code/, '<code v-pre');
    },
  },

  themeConfig: {
    logo: '/favicon.svg',
    nav: [
      { text: 'Get started', link: '/get-started' },
      { text: 'Tutorial', link: '/tutorial' },
      { text: 'Core package', link: '/core-package/' },
      { text: 'Optional packages', link: '/optional-packages/' },
      { text: 'Examples', link: '/examples/' },
      { text: 'Upstream docs', link: 'https://atlassian.design/components/pragmatic-drag-and-drop' },
    ],
    socialLinks: [{ icon: 'github', link: 'https://github.com/betocantu93/ember-pragmatic-dnd' }],
    sidebar: [
      {
        text: 'Introduction',
        items: [
          { text: 'About', link: '/about' },
          { text: 'Get started', link: '/get-started' },
          { text: 'Tutorial', link: '/tutorial' },
          { text: 'Ember bindings', link: '/ember' },
        ],
      },
      {
        text: 'Core package',
        link: '/core-package/',
        items: [
          {
            text: 'Adapters',
            collapsed: false,
            items: [
              { text: 'Element', link: '/core-package/adapters/element' },
              { text: 'Drag previews', link: '/core-package/adapters/drag-previews' },
              { text: 'Text selection', link: '/core-package/adapters/text-selection' },
              { text: 'External', link: '/core-package/adapters/external' },
            ],
          },
          { text: 'Drop targets', link: '/core-package/drop-targets' },
          { text: 'Monitors', link: '/core-package/monitors' },
          { text: 'Events', link: '/core-package/events' },
          { text: 'Utilities', link: '/core-package/utilities' },
          { text: 'Tracked state', link: '/core-package/tracked-state' },
          {
            text: 'Recipes',
            collapsed: true,
            items: [
              { text: 'Typing data', link: '/core-package/recipes/typing-data' },
              { text: 'Virtualization', link: '/core-package/recipes/virtualization' },
              { text: 'Isolating experiences', link: '/core-package/recipes/isolating-experiences' },
            ],
          },
          { text: 'Testing', link: '/core-package/testing' },
        ],
      },
      {
        text: 'Optional packages',
        link: '/optional-packages/',
        items: [
          { text: 'Hitbox', link: '/optional-packages/hitbox' },
          { text: 'Drop indicator', link: '/optional-packages/drop-indicator' },
          { text: 'Auto scroll', link: '/optional-packages/auto-scroll' },
          { text: 'Accessibility', link: '/optional-packages/accessibility' },
          { text: 'Live region', link: '/optional-packages/live-region' },
          { text: 'Flourish', link: '/optional-packages/flourish' },
        ],
      },
      {
        text: 'Examples',
        link: '/examples/',
        items: [
          { text: 'List', link: '/examples/list' },
          { text: 'Board', link: '/examples/board' },
          { text: 'Grid', link: '/examples/grid' },
          { text: 'Table', link: '/examples/table' },
          { text: 'Tree', link: '/examples/tree' },
          { text: 'Tree (legacy)', link: '/examples/tree-legacy' },
          { text: 'File', link: '/examples/file' },
          { text: 'Drawing', link: '/examples/drawing' },
          { text: 'Resizing', link: '/examples/resizing' },
          { text: 'Virtual list', link: '/examples/virtual-list' },
          { text: 'Pinned fields', link: '/examples/pinned-fields' },
          { text: 'Chess', link: '/examples/chess' },
          { text: '1,000 cards', link: '/examples/performance' },
        ],
      },
      {
        text: 'Guidelines',
        items: [
          { text: 'Accessibility', link: '/accessibility-guidelines' },
          { text: 'Web platform constraints', link: '/web-platform-design-constraints' },
        ],
      },
    ],
    search: { provider: 'local' },
    outline: { level: [2, 3] },
    footer: {
      message: 'MIT licensed. A port of Atlassian\'s Pragmatic drag and drop (Apache-2.0).',
    },
  },

  vite: {
    plugins: [
      ember(),
      babel({ babelHelpers: 'inline', extensions, exclude: notEmber }),
      dropEmbroiderVirtualAssets(),
    ],
    // ember() turns Vite's esbuild TS transform off (Babel compiles Ember's TS). Turn it back on for
    // the Vue side only: `<script lang="ts">` blocks and the theme's .ts.
    esbuild: { include: [/\.vue\?vue&.*lang\.ts$/, /[\\/]\.vitepress[\\/].*\.m?ts$/] },
    resolve: { extensions: [...extensions, '.vue'] },
    build: { minify: 'esbuild' },
    server: {
      port: 5173,
      fs: { allow: ['..'] },
      watch: { ignored: ['!**/node_modules/ember-pragmatic-dnd/**'] },
    },
  },
});
