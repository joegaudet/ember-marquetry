import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { z } from 'zod'
import { Button } from '@ember-joinery/ember'
import { defineCatalog, mergeCatalogs, replayChunks } from '@ember-marquetry/core'
import { Generation, Render } from '@ember-marquetry/ember'
import { catalog as joinery, Confirm, registry } from '@ember-marquetry/joinery'
import recording from '../../../recordings/signup.json'

// The Joinery catalog, and one action of the app.
const catalog = mergeCatalogs(
  joinery,
  defineCatalog({
    components: {},
    actions: {
      createAccount: {
        description: 'Makes an account.',
        params: z.strictObject({ name: z.string(), email: z.string(), plan: z.string() }),
      },
    },
  }),
)

export default class FirstRender extends Component {
  generation = new Generation({ owner: this, catalog })
  @tracked result = ''

  actions = {
    createAccount: (params: Record<string, unknown>) => {
      this.result = `createAccount: ${String(params['name'])}, ${String(params['email'])}, ${String(params['plan'])}`
    },
  }

  // A recorded model stream: the chunks play again at four times their recorded speed.
  play = () => {
    this.result = ''
    this.generation.run(replayChunks(recording.chunks, { speed: 4 }))
  }

  <template>
    <div class="demo">
      <div class="demo-controls">
        <Button data-test-play {{on "click" this.play}}>Play the recording</Button>
      </div>
      <Render
        @spec={{this.generation.spec}}
        @catalog={{catalog}}
        @registry={{registry}}
        @streaming={{this.generation.isStreaming}}
        @actions={{this.actions}}
        @Confirm={{Confirm}}
      />
      <p role="status" data-test-result>{{this.result}}</p>
    </div>
  </template>
}
