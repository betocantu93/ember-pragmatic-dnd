import Route from '@ember/routing/route';
import { findExample } from '#app/lib/registry.ts';

export default class ExampleRoute extends Route {
  async model(params: { package: string; example: string }) {
    const entry = findExample(params.package, params.example);
    if (!entry) return { missing: `${params.package}/${params.example}` };
    const module = await entry.load();
    return { component: module.default };
  }
}
