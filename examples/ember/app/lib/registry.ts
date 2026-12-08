/**
 * Every example is one file, `app/examples/<upstream package>/<upstream example id>.gts`, whose
 * default export is a component. They load lazily, so each is its own chunk. The docs site mounts
 * the same files (docs/.vitepress/theme/EmberMount.vue).
 */
const loaders = import.meta.glob<{ default: object; meta?: ExampleMeta }>('../examples/*/*.gts');

export interface ExampleMeta {
  title: string;
  /** Upstream source this example ports, relative to atlassian/pragmatic-drag-and-drop packages/. */
  upstream: string;
}

export interface ExampleEntry {
  package: string;
  example: string;
  load: () => Promise<{ default: object; meta?: ExampleMeta }>;
}

export const examples: ExampleEntry[] = Object.entries(loaders)
  .map(([path, load]) => {
    const [, pkg, example] = /\.\.\/examples\/([^/]+)\/([^/]+)\.gts$/.exec(path) ?? [];
    return { package: pkg!, example: example!, load };
  })
  .sort((a, b) => `${a.package}/${a.example}`.localeCompare(`${b.package}/${b.example}`));

export function findExample(pkg: string, example: string): ExampleEntry | undefined {
  return examples.find((e) => e.package === pkg && e.example === example);
}
