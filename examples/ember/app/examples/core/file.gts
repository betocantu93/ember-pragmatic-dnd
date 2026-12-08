/**
 * Port of `core/examples/file.tsx`: a drop target for files dragged in from outside the window
 * (external adapter). It is highlighted as soon as a file drag enters the window ("potential"),
 * and again while the files are over it; dropped file names are listed.
 */
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import type Owner from '@ember/owner';
import { dropTargetForExternal } from 'ember-pragmatic-dnd/adapter/drop-target-for-external';
import { monitorForExternal } from 'ember-pragmatic-dnd/adapter/monitor-for-external';
import type { TOC } from '@ember/component/template-only';
import { containsFiles } from '@atlaskit/pragmatic-drag-and-drop/utils/contains-files';
import { getFiles } from '@atlaskit/pragmatic-drag-and-drop/utils/get-files';
import { preventUnhandled } from '@atlaskit/pragmatic-drag-and-drop/utils/prevent-unhandled';
import type { ExternalDragType } from '@atlaskit/pragmatic-drag-and-drop/types';
import './global-styles.css';
import './file.css';

export const meta = { title: 'File', upstream: 'core/examples/file.tsx' };

const FileList: TOC<{ Args: { uploads: File[] } }> = <template>
  {{#if @uploads.length}}
    <ul data-testid="dropped-files">
      {{#each @uploads as |upload|}}
        <li>{{upload.name}}</li>
      {{/each}}
    </ul>
  {{/if}}
</template>;

class Uploader extends Component {
  @tracked state: 'idle' | 'potential' | 'over' = 'idle';
  @tracked uploads: File[] = [];

  constructor(owner: Owner, args: object) {
    super(owner, args);
    monitorForExternal(this, {
      canMonitor: containsFiles,
      onDragStart: () => {
        this.state = 'potential';
        preventUnhandled.start();
      },
      onDrop: () => {
        preventUnhandled.stop();
        this.state = 'idle';
      },
    });
  }

  onDragEnter = () => {
    this.state = 'over';
  };

  onDragLeave = () => {
    this.state = 'potential';
  };

  onDrop = ({ source }: { source: ExternalDragType['payload'] }) => {
    if (!source.items) return;
    const files: File[] = getFiles({ source });
    this.uploads = [...files, ...this.uploads];
  };

  get stateClass() {
    return this.state === 'over' ? 'is-over' : this.state === 'potential' ? 'is-potential' : '';
  }

  <template>
    <div class="file-app">
      <div
        data-testid="drop-target"
        class="file-drop-target {{this.stateClass}}"
        {{dropTargetForExternal
          canDrop=containsFiles
          onDragEnter=this.onDragEnter
          onDragLeave=this.onDragLeave
          onDrop=this.onDrop
        }}
      >
        <strong>Drop some files on me!</strong>
      </div>
      <FileList @uploads={{this.uploads}} />
    </div>
  </template>
}

export default Uploader;
