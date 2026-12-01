import Component from '@glimmer/component'
import { on } from '@ember/modifier'
import { Button } from '@ember-joinery/ember'
import { replayChunks } from '@ember-marquetry/core'
import { Generation, GenerationState, Render, type GenerationSource } from '@ember-marquetry/ember'
import { catalog, registry } from '@ember-marquetry/joinery'

// A small recording: three patch lines, 300 ms apart.
const lines = [
  { op: 'add', path: '/root', value: 'main' },
  {
    op: 'add',
    path: '/elements/main',
    value: { type: 'Card', props: { title: 'A status card' }, children: ['note'] },
  },
  {
    op: 'add',
    path: '/elements/note',
    value: { type: 'Text', props: { text: 'The last patch arrived.' } },
  },
]
const chunks = lines.map((line, index) => ({ at: index * 300, text: `${JSON.stringify(line)}\n` }))

interface Signature {
  Args: {
    /** Where the patches come from. The guide plays the recording; its test gives a scriptedStream. */
    source?: GenerationSource
  }
}

/** A component that renders a stream. Its test drives the stream one patch at a time. */
export default class TestingScriptedStream extends Component<Signature> {
  generation = new Generation({ owner: this, catalog })

  play = () => this.generation.run(this.args.source ?? replayChunks(chunks, { speed: 1 }))

  get statusText() {
    const { status } = this.generation
    if (status === GenerationState.Streaming) return 'Streaming'
    if (status === GenerationState.Done) return 'Done'
    return 'Idle'
  }

  <template>
    <div class="demo">
      <div class="demo-controls">
        <Button data-test-play {{on "click" this.play}}>Play</Button>
        <span data-test-status>{{this.statusText}}</span>
      </div>
      <Render
        @spec={{this.generation.spec}}
        @catalog={{catalog}}
        @registry={{registry}}
        @streaming={{this.generation.isStreaming}}
      />
    </div>
  </template>
}
