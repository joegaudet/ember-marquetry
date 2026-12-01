import Component from '@glimmer/component'
import { tracked } from '@glimmer/tracking'
import { on } from '@ember/modifier'
import { z } from 'zod'
import { Button } from '@ember-joinery/ember'
import { defineCatalog, mergeCatalogs, replayChunks } from '@ember-marquetry/core'
import { Generation, mergeRegistries, Render, type ActionEvent } from '@ember-marquetry/ember'
import { formwrightCatalog, formwrightRegistry } from '@ember-marquetry/formwright'
import { catalog as joinery, registry as joineryRegistry } from '@ember-marquetry/joinery'
import recording from '../../../recordings/signup-form.json'

// The Joinery catalog, the form elements, and one action of the app.
const catalog = mergeCatalogs(
  joinery,
  formwrightCatalog,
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
const registry = mergeRegistries(joineryRegistry, formwrightRegistry)

export default class FormsSignup extends Component {
  generation = new Generation({ owner: this, catalog })
  @tracked log = ''

  actions = {
    createAccount: (params: Record<string, unknown>) => `Made the account of ${String(params['email'])}`,
  }

  onAction = (event: ActionEvent) => {
    this.log = event.error ? String(event.error) : String(event.result ?? event.event)
  }

  play = () => {
    this.log = ''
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
        @onAction={{this.onAction}}
      />
      <p role="status" data-test-log>{{this.log}}</p>
    </div>
  </template>
}
