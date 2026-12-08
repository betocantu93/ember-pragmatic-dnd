import EmberApp from 'ember-strict-application-resolver';
import EmberRouter from '@ember/routing/router';

class Router extends EmberRouter {
  location = 'history';
  rootURL = '/';
}

Router.map(function () {
  // Mirrors upstream's `page.visitExample(group, package, example)` (see
  // tests/playwright/shim/integration-testing.ts): /examples/documentation/board, ...
  this.route('example', { path: '/examples/:package/:example' });
});

export class App extends EmberApp {
  modules = {
    './router': Router,
    ...import.meta.glob('./routes/**/*', { eager: true }),
    ...import.meta.glob('./templates/**/*', { eager: true }),
  };
}
