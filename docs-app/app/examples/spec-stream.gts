import Component from '@glimmer/component'
import { on } from '@ember/modifier'
import { Button } from '@ember-joinery/ember'
import { replayChunks } from '@ember-marquetry/core'
import { Generation, Render } from '@ember-marquetry/ember'
import { catalog, registry } from '@ember-marquetry/joinery'
import recording from '../../../recordings/grid-areas.json'

const json = (value: unknown) => JSON.stringify(value, null, 2)

export default class SpecStream extends Component {
  generation = new Generation({ owner: this, catalog })

  play = () => this.generation.run(replayChunks(recording.chunks, { speed: 4 }))

  <template>
    <div class="demo demo-wide">
      <div class="demo-controls">
        <Button data-test-play {{on "click" this.play}}>Play the recording</Button>
        <span data-test-patch-count>{{this.generation.patches.length}} patches</span>
      </div>
      <Render
        @spec={{this.generation.spec}}
        @catalog={{catalog}}
        @registry={{registry}}
        @streaming={{this.generation.isStreaming}}
      />
      <pre class="demo-output" data-test-spec-json>{{json this.generation.spec}}</pre>
    </div>
  </template>
}
