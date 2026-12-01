import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { Button } from '@ember-joinery/ember'
import { replayChunks } from '@ember-marquetry/core'
import { Generation, Render, type MarquetryError } from '@ember-marquetry/ember'
import { Inspector } from '@ember-marquetry/inspector'
import { catalog, registry } from '@ember-marquetry/joinery'
import recording from '../../../recordings/signup.json'

export default class InspectorPanel extends Component {
  generation = new Generation({ owner: this, catalog })
  @tracked state: Record<string, unknown> | undefined
  @tracked errors: readonly MarquetryError[] = []

  onStateChange = (state: Record<string, unknown>) => (this.state = state)
  onError = (error: MarquetryError) => (this.errors = [...this.errors, error])

  play = () => this.generation.run(replayChunks(recording.chunks, { speed: 4 }))

  <template>
    <div class="demo demo-wide">
      <div class="demo-controls">
        <Button data-test-play {{on "click" this.play}}>Play the recording</Button>
      </div>
      <Render
        @spec={{this.generation.spec}}
        @catalog={{catalog}}
        @registry={{registry}}
        @streaming={{this.generation.isStreaming}}
        @onStateChange={{this.onStateChange}}
        @onError={{this.onError}}
      />
      <Inspector
        @spec={{this.generation.spec}}
        @catalog={{catalog}}
        @streaming={{this.generation.isStreaming}}
        @patches={{this.generation.patches}}
        @streamErrors={{this.generation.errors}}
        @state={{this.state}}
        @errors={{this.errors}}
      />
    </div>
  </template>
}
