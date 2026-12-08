/**
 * Port of `live-region/examples/00-basic.vr.ap.tsx`: announces a message in the (visually hidden)
 * live region when rendered, and cleans the live region up when removed.
 */
import Component from '@glimmer/component';
import { registerDestructor } from '@ember/destroyable';
import type Owner from '@ember/owner';
import { announce, cleanup } from '@atlaskit/pragmatic-drag-and-drop-live-region';

export const meta = { title: 'Live region', upstream: 'live-region/examples/00-basic.vr.ap.tsx' };

export default class BasicExample extends Component {
  constructor(owner: Owner, args: object) {
    super(owner, args);
    announce('Test message');
    registerDestructor(this, cleanup);
  }

  <template>
    <p>This page has a live region announcement but it is visually hidden.</p>
  </template>
}
