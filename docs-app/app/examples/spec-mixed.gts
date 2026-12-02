import Component from '@glimmer/component'
import { on } from '@ember/modifier'
import { Button } from '@ember-joinery/ember'
import { Generation, Render } from '@ember-marquetry/ember'
import { catalog, registry } from '@ember-marquetry/joinery'

// A reply with prose and patch lines. In mixed mode, a line that is not a patch is text.
const reply = [
  'Here is the status of the build.',
  JSON.stringify({ op: 'add', path: '/root', value: 'status' }),
  JSON.stringify({
    op: 'add',
    path: '/elements/status',
    value: { type: 'Badge', props: { text: 'Passed', icon: 'circle-check' } },
  }),
  'It passed.',
]

// The reply in chunks of 16 characters, as a network gives it.
async function* chunksOf(text: string) {
  for (let at = 0; at < text.length; at += 16) yield await Promise.resolve(text.slice(at, at + 16))
}

export default class SpecMixed extends Component {
  generation = new Generation({ owner: this, catalog, mixed: true })

  play = () => this.generation.run(chunksOf(reply.join('\n')))

  <template>
    <div class="demo">
      <div class="demo-controls">
        <Button data-test-play {{on "click" this.play}}>Play the reply</Button>
        <span data-test-errors>{{this.generation.errors.length}} bad lines</span>
      </div>
      <p data-test-prose>{{this.generation.text}}</p>
      <Render
        @spec={{this.generation.spec}}
        @catalog={{catalog}}
        @registry={{registry}}
        @streaming={{this.generation.isStreaming}}
      />
    </div>
  </template>
}
